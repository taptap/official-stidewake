-- GPU FFT ocean (Tessendorf): spectrum evolution, 2x8 Stockham inverse FFT
-- stages, displacement/normal resolve, then a deferred PBR surface.
-- Pipeline adapted from Tests/SurfaceShader/fixtures/surface_shader_compute_ocean.
local spectrum = require("spectrum")

local Ocean = {}

local N, LENGTH = 256, 128
local SEA_LEVEL = 0.0

local pipeline = {}
---@type Material
local material
---@type StaticModel
local surface
Ocean.heightScale = 0.6
Ocean.choppiness = 1.1
Ocean.compact = false

local function check(pass, ok)
    if not ok then error(pass:GetLastError()) end
end

local function createPass(name)
    local pass = ComputeDispatch:new()
    check(pass, pass:SetShader("Shaders/BLGL/" .. name .. ".shader"))
    return pass
end

local function createPipeline()
    local initial = spectrum.create(N, LENGTH, { windSpeed = 11.0, windDir = Vector2(1.0, 0.45) })
    pipeline.spectrum = createPass("OceanSpectrumCS")
    assert(pipeline.spectrum:CreateBuffer("initial_spectrum", N * N, initial), pipeline.spectrum:GetLastError())
    pipeline.hx = { pipeline.spectrum:CreateBuffer("height_dx", N * N), ComputeBuffer:new() }
    pipeline.z = { pipeline.spectrum:CreateBuffer("dz", N * N), ComputeBuffer:new() }
    assert(pipeline.hx[1] and pipeline.z[1], pipeline.spectrum:GetLastError())
    assert(pipeline.hx[2]:SetSize("vec4", N * N), pipeline.hx[2]:GetLastError())
    assert(pipeline.z[2]:SetSize("vec4", N * N), pipeline.z[2]:GetLastError())
    pipeline.fft = createPass("OceanFftCS")
    pipeline.resolve = createPass("OceanResolveCS")
    pipeline.displacement = pipeline.resolve:CreateImage2D("displacement_map", N, N*2)
    pipeline.previous = pipeline.resolve:CreateImage2D("displacement_map", N, N*2)
    assert(pipeline.displacement and pipeline.previous, pipeline.resolve:GetLastError())
end

local function dispatch(time)
    local sp = pipeline.spectrum
    check(sp, sp:SetShaderParameter("elapsed", time))
    check(sp, sp:DispatchThreads(N, N))
    local src, dst = 1, 2
    local fft = pipeline.fft
    for axis = 0, 1 do
        check(fft, fft:SetShaderParameter("vertical", axis == 1))
        local span = 1
        while span < N do
            check(fft, fft:SetShaderParameter("span", span))
            check(fft, fft:SetBuffer("source_hx", pipeline.hx[src]))
            check(fft, fft:SetBuffer("source_z", pipeline.z[src]))
            check(fft, fft:SetBuffer("target_hx", pipeline.hx[dst]))
            check(fft, fft:SetBuffer("target_z", pipeline.z[dst]))
            check(fft, fft:DispatchThreads(N, N))
            src, dst, span = dst, src, span * 2
        end
    end
    local rs = pipeline.resolve
    pipeline.previous,pipeline.displacement=pipeline.displacement,pipeline.previous
    check(rs,rs:SetImage("displacement_map",pipeline.displacement,0))
    check(rs, rs:SetShaderParameter("choppiness", Ocean.choppiness))
    check(rs, rs:SetShaderParameter("height_scale", Ocean.heightScale))
    check(rs, rs:SetBuffer("spatial_hx", pipeline.hx[src]))
    check(rs, rs:SetBuffer("spatial_z", pipeline.z[src]))
    check(rs, rs:DispatchThreads(N, N))
end

---@param node Node
local function createSurface(node,kind,segments)
    local xml=assert(cache:GetResource("XMLFile","Prefabs/"..kind..".xml"))
    local raw=xml:ToString("")
    local uri=raw:match('Material;(uuid://[^"]+)')
    if uri and not cache:Exists(uri) then
        xml=XMLFile:new()
        assert(xml:FromString((raw:gsub('Material;uuid://[^"]+','Material;Materials/'..kind..'.xml'))))
    end
    -- WaterBody only queries a drawable on its own node. Loading the whole
    -- prefab onto that node would also replace the domain on a fallback.
    local prefab=Node()
    assert(prefab:LoadXML(xml:GetRoot()))
    surface=node:CloneComponent(prefab:GetComponent("StaticModel")) --[[@as StaticModel]]
    -- The prefab defines the material; subdivide its plane for vertex displacement.
    local model = PlaneGeometry(1, 1, segments, segments):ToModel()
    model.boundingBox = BoundingBox(Vector3(-5000, -20, -5000), Vector3(5000, 20, 5000))
    surface.model = model
    material=assert(surface:GetMaterial(0),kind)
    surface.castShadows = false
    surface:SetOccludee(false)
end

local function compact(reason)
    print("[Tidewake] PBR swell: "..tostring(reason))
    if surface then surface:Remove() end
    pipeline={}
    Ocean.compact=true
    spectrum.swell()
    -- Stay below the 16-bit index limit on older phones.
    createSurface(Ocean.body.node,"Swell",224)
end

local function startFFT()
    createPipeline()
    dispatch(0)
    createSurface(Ocean.body.node,"Ocean",512)
    dispatch(0)
    material:SetSurfaceTexture("displacement_map",pipeline.displacement)
    material:SetSurfaceTexture("last_map",pipeline.previous)
end

local failed=false
function TideComputeFailed()
    if not engine.exiting then failed=true end
end

function Ocean.Create(scene)
    local node=scene:CreateChild("Ocean")
    local body=node:CreateComponent("WaterBody")
    body:SetBounds(Vector3(-1500,-65,-1500),Vector3(1500,10,1700))
    -- Mean water level for the nautical chart (GPU surface performs wave queries).
    node:CreateComponent("PlaneWaterSurface"):SetHeight(0)
    Ocean.world=scene:GetWaterWorld()
    body:SetPriority(2)
    body:SetMediumEnabled(true)
    body:SetMediumAbsorption(Vector3(.031,.01,.005))
    body:SetMediumScattering(Vector3(.007,.021,.028))
    body:SetMediumPhaseG(.35)
    local caustic=assert(cache:GetResource("Material","Materials/Littoral/Irradiance.xml"))
    Ocean.caustic=caustic
    body:SetCausticsMaterial(caustic)
    body:SetCausticsExtent(82)
    local underwater=Material:new()
    underwater:SetShaderParameter("UnderwaterAbsorption",Variant(Vector4(6,2,1,96)))
    underwater:SetShaderParameter("UnderwaterFog",Variant(Vector4(150,.026,.18,.002)))
    body:SetUnderwaterMaterial(underwater)
    Ocean.body=body
    if require("touch").mobile or not ComputeDispatch or not graphics:GetComputeShaderSupport() then
        compact(GetNativePlatform())
    else
        SubscribeToEvent("ComputeDispatchFailed", "TideComputeFailed")
        local ok,reason=pcall(startFFT)
        if not ok then compact(reason) end
    end
end

--- Advance the simulation and push per-frame material state.
-- @param time   simulation time in seconds
-- @param camPos camera world position (grid follows it)
-- @param params table of material uniforms (Variant-ready values)
function Ocean.Update(time, camPos, params)
    Ocean.caustic:SetShaderParameter("clock_s",Variant(time))
    if not Ocean.compact then
        local state=renderer:GetViewport(0):GetWaterState()
        if failed or (state and not state:IsSupported()) then
            compact(failed and "ComputeDispatchFailed" or state:GetLastError())
        else
            local ok,reason=pcall(dispatch,time)
            if not ok then compact(reason) end
        end
    end
    if Ocean.compact then
        for i,w in ipairs(spectrum.waves) do
            material:SetShaderParameter("wave"..(i-1),Variant(Vector4(w[1],w[2],(w[3]*time+w[4])%(2*math.pi),w[5]*Ocean.heightScale)))
        end
    else
        material:SetSurfaceTexture("displacement_map", pipeline.displacement)
        material:SetSurfaceTexture("last_map", pipeline.previous)
    end
    -- Snap to the finest grid spacing so near vertices stay on the same texels.
    local step = LENGTH / N
    local cx = math.floor(camPos.x / step + 0.5) * step
    local cz = math.floor(camPos.z / step + 0.5) * step
    material:SetShaderParameter("ocean_center", Variant(Vector3(cx, SEA_LEVEL, cz)))
    material:SetShaderParameter("time_s", Variant(time))
    for name, value in pairs(params) do
        material:SetShaderParameter(name, Variant(value))
    end
end

Ocean.SEA_LEVEL = SEA_LEVEL
return Ocean
