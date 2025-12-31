const _ok_rc = 0

function _check_internal(rc::Integer, context::AbstractString)
    rc == _ok_rc || throw(ErrorException("eGrabber call failed (" * context * ") rc=" * string(rc)))
    return nothing
end

function _with_std_string(f::Function)
    out = Ref{LibEGrabber.std_string}()
    _check_internal(LibEGrabber.eustd_string_create(out), "std_string_create")
    try
        return f(out)
    finally
        LibEGrabber.eustd_string_destroy(out[])
    end
end

function _std_string_to_julia(str::LibEGrabber.std_string)
    c_str = Ref{Cstring}()
    _check_internal(LibEGrabber.eustd_string_c_str(str, c_str), "std_string_c_str")
    return unsafe_string(c_str[])
end

function _std_string_to_julia(str::Base.RefValue{LibEGrabber.std_string})
    return _std_string_to_julia(str[])
end

function _with_vector_std_string(f::Function)
    out = Ref{LibEGrabber.std_vector_std_string}()
    _check_internal(LibEGrabber.eustd_vector_std_string_create(out), "std_vector_std_string_create")
    try
        return f(out[])
    finally
        LibEGrabber.eustd_vector_std_string_destroy(out[])
    end
end

function _vector_std_string_to_julia(vec::LibEGrabber.std_vector_std_string)
    count = Ref{Csize_t}()
    _check_internal(LibEGrabber.eustd_vector_std_string_size(vec, count), "std_vector_std_string_size")
    n = Int(count[])
    out = Vector{String}(undef, n)
    for i in 0:(n - 1)
        out[i + 1] = _with_std_string() do str
            _check_internal(LibEGrabber.eustd_vector_std_string_atFs(vec, Csize_t(i), str), "std_vector_std_string_at")
            _std_string_to_julia(str)
        end
    end
    return out
end

function _with_vector_char(f::Function)
    out = Ref{LibEGrabber.std_vector_char}()
    _check_internal(LibEGrabber.eustd_vector_char_create(out), "std_vector_char_create")
    try
        return f(out[])
    finally
        LibEGrabber.eustd_vector_char_destroy(out[])
    end
end

function _vector_char_to_julia(vec::LibEGrabber.std_vector_char)
    count = Ref{Csize_t}()
    _check_internal(LibEGrabber.eustd_vector_char_size(vec, count), "std_vector_char_size")
    n = Int(count[])
    out = Vector{UInt8}(undef, n)
    for i in 0:(n - 1)
        c_val = Ref{Cchar}()
        _check_internal(LibEGrabber.eustd_vector_char_atFs(vec, Csize_t(i), c_val), "std_vector_char_at")
        out[i + 1] = UInt8(c_val[])
    end
    return out
end
