module EGrabber

using Libdl

const _default_libname = "libegrabber.so"
const _egrabber_env = "EURESYS_EGRABBER_LIB64"

"""Return the configured eGrabber shared library path or fall back to the default name."""
function egrabber_lib_path()
    env_path = Base.get(ENV, _egrabber_env, "")
    return isempty(env_path) ? _default_libname : env_path
end

"""Ensure the eGrabber library directory is in the loader search path."""
function init_library_path!()
    env_path = Base.get(ENV, _egrabber_env, "")
    if isempty(env_path)
        return ""
    end
    lib_dir = isdir(env_path) ? env_path : dirname(env_path)
    if !isempty(lib_dir) && !(lib_dir in Libdl.DL_LOAD_PATH)
        Base.push!(Libdl.DL_LOAD_PATH, lib_dir)
    end
    return lib_dir
end

"""Load the eGrabber shared library and return its handle."""
function load_egrabber()
    init_library_path!()
    return Libdl.dlopen(egrabber_lib_path())
end

if isfile(joinpath(@__DIR__, "LibEGrabber.jl"))
    include("LibEGrabber.jl")
    include("ffi_helpers.jl")
    include("constants.jl")
    include("pixelformats.jl")
    include("info.jl")
    include("errors.jl")
    include("runtime.jl")
    include("egentl.jl")
    include("query.jl")
    include("action.jl")
    include("python_api.jl")
end

end # module
