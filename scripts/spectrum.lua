-- Analytic fallback for devices without the engine HDR water pass.
local M = {}
local tau = 2 * math.pi
local GRAVITY = 9.81

-- Compact spectrum for the ordinary mobile vertex pass. Keep most of the
-- long-wave energy, plus shorter cross seas to break up the silhouette.
function M.swell()
    local function wave(length, heading, phase, height)
        local k = tau / length
        local a = math.rad(heading)
        return {-k * math.cos(a), -k * math.sin(a), math.sqrt(GRAVITY * k), phase, height}
    end
    M.waves={
        wave(74,-12,5.63,.25), wave(49,17,3.04,.22),
        wave(37,31,1.28,.28), wave(28,9,4.34,.18),
        wave(19,51,1.65,.116), wave(13,-19,4.02,.083),
        wave(8.7,21,2.3,.052), wave(5.4,64,3.72,.029)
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
