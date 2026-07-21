module EGrabber

using Libdl

const _default_libname = if Sys.iswindows()
    "egrabber.dll"
elseif Sys.isapple()
    "libegrabber.dylib"
else
    "libegrabber.so"
end
const _egrabber_env = "EURESYS_EGRABBER_LIB64"

"""Return the configured eGrabber shared library path or fall back to the default name."""
function egrabber_lib_path()
    env_path = Base.get(ENV, _egrabber_env, "")
    if isempty(env_path) && Sys.islinux()
        return _default_libname
    end
    return isdir(env_path) ? joinpath(env_path, _default_libname) : env_path
end

"""Ensure the eGrabber library directory is in the loader search path."""
function init_library_path!()
    env_path = Base.get(ENV, _egrabber_env, "")
    lib_dir = ""
    if isempty(env_path)
        for candidate in ("/opt/euresys/egrabber/lib/x86_64", "/opt/euresys/egrabber/lib")
            if isdir(candidate)
                lib_dir = candidate
                break
            end
        end
    else
        lib_dir = isdir(env_path) ? env_path : dirname(env_path)
    end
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

function __init__()
    init_library_path!()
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
    include("clserial.jl")
end

end # module
