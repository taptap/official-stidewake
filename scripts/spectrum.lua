-- Tessendorf initial spectrum h0(k) for the GPU FFT ocean.
-- Directional Phillips spectrum with small-wave suppression, deterministic seed.
-- Adapted from Tests/SurfaceShader/fixtures/surface_shader_compute_ocean/scripts/spectrum.lua.
local M = {}
local tau = 2 * math.pi
local GRAVITY = 9.81

--- Build the initial complex amplitudes h0(k) for an n x n grid.
-- @param n            grid resolution (power of two)
-- @param patchLength  world size of one periodic patch in meters
-- @param opts         { windSpeed (m/s), windDir (Vector2), amplitude, suppress (m), seed }
-- @return VectorBuffer of n*n Vector4 (re, im, 0, 0) ready for ComputeDispatch:CreateBuffer
function M.create(n, patchLength, opts)
    opts = opts or {}
    local windSpeed = opts.windSpeed or 11.0
    local wx, wz = 1.0, 0.45
    if opts.windDir then wx, wz = opts.windDir.x, opts.windDir.y end
    local wl = math.sqrt(wx * wx + wz * wz)
    wx, wz = wx / wl, wz / wl
    local amplitude = opts.amplitude or 0.0022
    local suppress = opts.suppress or 0.18
    local seed = opts.seed or 7183

    M.waves={}
    local initial = VectorBuffer()
    local dk = tau / patchLength
    local windLength = windSpeed * windSpeed / GRAVITY
    local function random()
        seed = seed * 16807 % 2147483647
        return seed / 2147483647
    end
    for y = 0, n - 1 do
        for x = 0, n - 1 do
            local kx = (x > n / 2 and x - n or x) * dk
            local kz = (y > n / 2 and y - n or y) * dk
            local k2 = kx * kx + kz * kz
            local k = math.sqrt(k2)
            local power = 0
            -- Nyquist axes have no unique signed direction for horizontal displacement.
            if k > 0 and x ~= n / 2 and y ~= n / 2 then
                local alignment = (kx * wx + kz * wz) / k
                -- Waves travelling against the wind are strongly damped rather than removed.
                local directional = alignment * alignment
                if alignment < 0 then directional = directional * 0.07 end
                power = amplitude * math.exp(-1 / (k2 * windLength * windLength)) / (k2 * k2)
                    * directional * math.exp(-k2 * suppress * suppress)
            end
            local radius, angle = math.sqrt(-2 * math.log(math.max(random(), 1e-9))), tau * random()
            local scale = math.sqrt(power * 0.5) * n * n * dk
            if k>0 and k<.84 and scale*radius>n*n*.00048 then
                -- The conjugate half doubles the real term. Length-weighting is a
                -- keel-sized low pass so capillary waves cannot shake the camera.
                local a=radius*scale*2/(n*n)*math.exp(-1.3*k2)
                M.waves[#M.waves+1]={kx,kz,math.sqrt(9.81*k),angle,a}
            end
            initial:WriteVector4(Vector4(radius * math.cos(angle) * scale, radius * math.sin(angle) * scale, 0, 0))
        end
    end
    return initial
end

-- Compact spectrum for the ordinary mobile vertex pass. Keep most of the
-- long-wave energy, plus shorter cross seas to break up the silhouette.
function M.swell()
    M.waves={
        {.049,.049,.825,5.63,.41}, {.049,0,.694,3.04,.36},
        {.098,.049,1.038,1.28,.27}, {.049,.098,1.038,4.34,.19},
        {.26,-.12,1.676,1.65,.24}, {.13,.47,2.19,4.02,.16},
        {-.71,.38,2.81,2.3,.109}, {1.23,.24,3.51,3.72,.058}
    }
end

-- Shore spray and the tender follow elevation only. Keep the phase and
-- accumulation order identical to the hull's tangent-plane sample.
local cos=math.cos
function M.height(x,z,t,scale)
    local waves,h=M.waves,0
    for i=1,#waves do
        local w=waves[i]
        h=h+w[5]*cos(w[1]*x+w[2]*z+w[3]*t+w[4])
    end
    return h*scale
end

-- Reconstruct the long-wave elevation and the tangent plane of the same
-- spectrum that drives the GPU. No stall, staging texture or readback.
function M.sample(x,z,t,scale)
    local h,dx,dz=0,0,0
    for _,w in ipairs(M.waves) do
        local a=w[1]*x+w[2]*z+w[3]*t+w[4]
        local grad=-w[5]*math.sin(a)
        h=h+w[5]*math.cos(a)
        dx=dx+grad*w[1]
        dz=dz+grad*w[2]
    end
    return h*scale,dx*scale,dz*scale
end
return M
