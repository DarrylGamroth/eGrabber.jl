export EGrabberError, EGrabberLibraryError, StdException, StdRuntimeError, StdLogicError
export GenTLException, CtiLoadingError, MissingGentlSymbol, UnexpectedDataType, UnexpectedDataSize
export ClientError, GenapiError, ThreadError, InternalError, NotAllowed

abstract type EGrabberError <: Exception end

struct EGrabberLibraryError <: EGrabberError
    message::String
end

struct StdException <: EGrabberError
    message::String
end

struct StdRuntimeError <: EGrabberError
    message::String
end

struct StdLogicError <: EGrabberError
    message::String
end

struct GenTLException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CtiLoadingError <: EGrabberError
    message::String
    path::String
end

struct MissingGentlSymbol <: EGrabberError
    message::String
    path::String
    symbol::String
end

struct UnexpectedDataType <: EGrabberError
    message::String
    type::Int32
end

struct UnexpectedDataSize <: EGrabberError
    message::String
    expected::Int
    returned::Int
end

struct ClientError <: EGrabberError
    message::String
end

struct GenapiError <: EGrabberError
    message::String
    code::Int32
    parameters::Vector{Any}
end

struct ThreadError <: EGrabberError
    message::String
end

struct InternalError <: EGrabberError
    message::String
end

struct NotAllowed <: EGrabberError
    message::String
end

Base.showerror(io::IO, err::EGrabberError) = print(io, getfield(err, :message))

include("errors_genapi_messages.jl")
include("errors_generated.jl")

for t in values(_GENTL_ERROR_TYPE_MAP)
    @eval export $(Symbol(nameof(t)))
end

function _format_message(template::AbstractString, params::Vector{Any})
    out = String(template)
    out = replace(out, r"\{\d+\}" => placeholder -> begin
        ix = tryparse(Int, placeholder[2:(end - 1)])
        if ix === nothing
            return String(placeholder)
        end
        jx = ix + 1
        if 1 <= jx <= length(params)
            return string(params[jx])
        end
        return String(placeholder)
    end)
    for p in params
        out = replace(out, "{}" => string(p), count=1)
    end
    return out
end

function _std_exception_message(box)
    msg = Ref{Cstring}()
    _check_internal(LibEGrabber.eustd_exception_what(convert(LibEGrabber.std_exception, box), msg), "std_exception_what")
    return unsafe_string(msg[])
end

function _std_runtime_error_message(box)
    msg = Ref{Cstring}()
    _check_internal(LibEGrabber.eustd_runtime_error_what(convert(LibEGrabber.std_runtime_error, box), msg), "std_runtime_error_what")
    return unsafe_string(msg[])
end

function _std_logic_error_message(box)
    msg = Ref{Cstring}()
    _check_internal(LibEGrabber.eustd_logic_error_what(convert(LibEGrabber.std_logic_error, box), msg), "std_logic_error_what")
    return unsafe_string(msg[])
end

function _gentl_exception_from_box(box::LibEGrabber.Eur_gentl_error)
    gc_err = Ref{LibEGrabber.GC_ERROR}()
    _check_internal(LibEGrabber.eufrom_box_Eur_gentl_error_gc_err(box, gc_err), "gentl_error_gc_err")
    desc = _with_std_string() do str
        _check_internal(LibEGrabber.eufrom_box_Eur_gentl_error_description(box, str), "gentl_error_description")
        _std_string_to_julia(str)
    end
    message = isempty(desc) ? "GenTL error $(gc_err[])" : desc
    err_type = Base.get(_GENTL_ERROR_TYPE_MAP, Int32(gc_err[]), GenTLException)
    return err_type(message, Int32(gc_err[]))
end

function _genapi_error_from_box(box::LibEGrabber.Eur_genapi_error)
    code = Ref{LibEGrabber.GENAPI_ERROR_CODE}()
    _check_internal(LibEGrabber.eufrom_box_Eur_genapi_error(box, code), "genapi_error_code")
    count = Ref{Csize_t}()
    _check_internal(LibEGrabber.eugenapi_error_parameter_count(box, count), "genapi_error_parameter_count")
    params = Vector{Any}(undef, Int(count[]))
    for i in 0:(Int(count[]) - 1)
        ptype = Ref{LibEGrabber.GENAPI_ERROR_PARAMETER_TYPE}()
        _check_internal(LibEGrabber.eugenapi_error_parameter_typeFs(box, Csize_t(i), ptype), "genapi_error_parameter_type")
        if ptype[] == LibEGrabber.GENAPI_ERROR_PARAMETER_TYPE_STRING
            params[i + 1] = _with_std_string() do str
                _check_internal(LibEGrabber.eugenapi_error_string_parameterASsFs(box, Csize_t(i), str), "genapi_error_string_parameter")
                _std_string_to_julia(str)
            end
        elseif ptype[] == LibEGrabber.GENAPI_ERROR_PARAMETER_TYPE_INTEGER
            val = Ref{Int64}()
            _check_internal(LibEGrabber.eugenapi_error_integer_parameterFs(box, Csize_t(i), val), "genapi_error_integer_parameter")
            params[i + 1] = val[]
        elseif ptype[] == LibEGrabber.GENAPI_ERROR_PARAMETER_TYPE_FLOAT
            val = Ref{Cdouble}()
            _check_internal(LibEGrabber.eugenapi_error_float_parameterFs(box, Csize_t(i), val), "genapi_error_float_parameter")
            params[i + 1] = Float64(val[])
        else
            params[i + 1] = "?"
        end
    end
    template = Base.get(_GENAPI_ERROR_MSG, Int32(code[]), "Unknown error")
    msg = _format_message(template, params)
    full = "GenApi error code $(code[]): $(msg)"
    return GenapiError(full, Int32(code[]), params)
end

function _get_egrabber_lib_error()
    code = Ref{LibEGrabber.CEGRABBER_ERROR}()
    _check_internal(LibEGrabber.euInternal_lastError_getCode(code), "lastError_getCode")
    err_code = Int32(code[])
    handler = Base.get(_LIB_ERROR_HANDLERS, err_code, nothing)
    if handler === nothing
        return EGrabberLibraryError("Unknown eGrabber error code $(err_code)")
    end
    return handler()
end

function _check(rc::Integer, context::AbstractString)
    rc == _ok_rc && return nothing
    err = _get_egrabber_lib_error()
    throw(err)
end

function _handle_cti_loading_error()
    box = Ref{LibEGrabber.Eur_cti_loading_error}()
    _check_internal(LibEGrabber.euInternal_lastError_getAEur_cti_loading_error(box), "lastError_cti_loading_error")
    try
        path = _with_std_string() do str
            _check_internal(LibEGrabber.eufrom_box_Eur_cti_loading_error_path(box[], str), "cti_loading_error_path")
            _std_string_to_julia(str)
        end
        return CtiLoadingError("Cannot load $(path)", path)
    finally
        LibEGrabber.eucti_loading_error_destroy(box[])
    end
end

function _handle_missing_gentl_symbol()
    box = Ref{LibEGrabber.Eur_missing_gentl_symbol}()
    _check_internal(LibEGrabber.euInternal_lastError_getAEur_missing_gentl_symbol(box), "lastError_missing_gentl_symbol")
    try
        path = _with_std_string() do str
            _check_internal(LibEGrabber.eufrom_box_Eur_missing_gentl_symbol_path(box[], str), "missing_gentl_symbol_path")
            _std_string_to_julia(str)
        end
        symbol = _with_std_string() do str
            _check_internal(LibEGrabber.eufrom_box_Eur_missing_gentl_symbol_symbol(box[], str), "missing_gentl_symbol_symbol")
            _std_string_to_julia(str)
        end
        msg = "Missing symbol $(symbol) in $(path)"
        return MissingGentlSymbol(msg, path, symbol)
    finally
        LibEGrabber.eumissing_gentl_symbol_destroy(box[])
    end
end

function _handle_unexpected_data_type()
    box = Ref{LibEGrabber.Eur_unexpected_data_type}()
    _check_internal(LibEGrabber.euInternal_lastError_getAEur_unexpected_data_type(box), "lastError_unexpected_data_type")
    try
        dtype = Ref{LibEGrabber.INFO_DATATYPE}()
        _check_internal(LibEGrabber.eufrom_box_Eur_unexpected_data_type(box[], dtype), "unexpected_data_type")
        msg = "Unexpected data type $(Int32(dtype[]))"
        return UnexpectedDataType(msg, Int32(dtype[]))
    finally
        LibEGrabber.euunexpected_data_type_destroy(box[])
    end
end

function _handle_unexpected_data_size()
    box = Ref{LibEGrabber.Eur_unexpected_data_size}()
    _check_internal(LibEGrabber.euInternal_lastError_getAEur_unexpected_data_size(box), "lastError_unexpected_data_size")
    try
        expected = Ref{Csize_t}()
        returned = Ref{Csize_t}()
        _check_internal(LibEGrabber.eufrom_box_Eur_unexpected_data_sizeFspsp(box[], expected, returned), "unexpected_data_size")
        msg = "Unexpected data size, expected $(Int(expected[])) but got $(Int(returned[]))"
        return UnexpectedDataSize(msg, Int(expected[]), Int(returned[]))
    finally
        LibEGrabber.euunexpected_data_size_destroy(box[])
    end
end

function _handle_client_error()
    box = Ref{LibEGrabber.Eur_client_error}()
    _check_internal(LibEGrabber.euInternal_lastError_getAEur_client_error(box), "lastError_client_error")
    try
        msg = _std_runtime_error_message(box[])
        return ClientError(msg)
    finally
        LibEGrabber.euclient_error_destroy(box[])
    end
end

function _handle_gentl_error()
    box = Ref{LibEGrabber.Eur_gentl_error}()
    _check_internal(LibEGrabber.euInternal_lastError_getAEur_gentl_error(box), "lastError_gentl_error")
    try
        return _gentl_exception_from_box(box[])
    finally
        LibEGrabber.eugentl_error_destroy(box[])
    end
end

function _handle_genapi_error()
    box = Ref{LibEGrabber.Eur_genapi_error}()
    _check_internal(LibEGrabber.euInternal_lastError_getAEur_genapi_error(box), "lastError_genapi_error")
    try
        return _genapi_error_from_box(box[])
    finally
        LibEGrabber.eugenapi_error_destroy(box[])
    end
end

function _handle_thread_error()
    box = Ref{LibEGrabber.Eur_thread_error}()
    _check_internal(LibEGrabber.euInternal_lastError_getAEur_thread_error(box), "lastError_thread_error")
    try
        msg = _std_runtime_error_message(box[])
        return ThreadError(msg)
    finally
        LibEGrabber.euthread_error_destroy(box[])
    end
end

function _handle_internal_error()
    box = Ref{LibEGrabber.Eur_internal_error}()
    _check_internal(LibEGrabber.euInternal_lastError_getAEur_internal_error(box), "lastError_internal_error")
    try
        msg = _std_runtime_error_message(box[])
        return InternalError(msg)
    finally
        LibEGrabber.euinternal_error_destroy(box[])
    end
end

function _handle_not_allowed()
    box = Ref{LibEGrabber.Eur_not_allowed}()
    _check_internal(LibEGrabber.euInternal_lastError_getAEur_not_allowed(box), "lastError_not_allowed")
    try
        msg = _std_runtime_error_message(box[])
        return NotAllowed(msg)
    finally
        LibEGrabber.eunot_allowed_destroy(box[])
    end
end

function _handle_std_runtime_error()
    box = Ref{LibEGrabber.std_runtime_error}()
    _check_internal(LibEGrabber.euInternal_lastError_getAstd_runtime_error(box), "lastError_std_runtime_error")
    try
        msg = _std_runtime_error_message(box[])
        return StdRuntimeError(msg)
    finally
        LibEGrabber.eustd_runtime_error_destroy(box[])
    end
end

function _handle_std_logic_error()
    box = Ref{LibEGrabber.std_logic_error}()
    _check_internal(LibEGrabber.euInternal_lastError_getAstd_logic_error(box), "lastError_std_logic_error")
    try
        msg = _std_logic_error_message(box[])
        return StdLogicError(msg)
    finally
        LibEGrabber.eustd_logic_error_destroy(box[])
    end
end

function _handle_std_exception()
    box = Ref{LibEGrabber.std_exception}()
    _check_internal(LibEGrabber.euInternal_lastError_getAstd_exception(box), "lastError_std_exception")
    try
        msg = _std_exception_message(box[])
        return StdException(msg)
    finally
        LibEGrabber.eustd_exception_destroy(box[])
    end
end

const _LIB_ERROR_HANDLERS = Dict{Int32, Function}(
    LibEGrabber.CEGRABBER_CTI_LOADING_ERROR => _handle_cti_loading_error,
    LibEGrabber.CEGRABBER_MISSING_GENTL_SYMBOL => _handle_missing_gentl_symbol,
    LibEGrabber.CEGRABBER_UNEXPECTED_DATA_TYPE => _handle_unexpected_data_type,
    LibEGrabber.CEGRABBER_UNEXPECTED_DATA_SIZE => _handle_unexpected_data_size,
    LibEGrabber.CEGRABBER_CLIENT_ERROR => _handle_client_error,
    LibEGrabber.CEGRABBER_GENTL_ERROR => _handle_gentl_error,
    LibEGrabber.CEGRABBER_GENAPI_ERROR => _handle_genapi_error,
    LibEGrabber.CEGRABBER_THREAD_ERROR => _handle_thread_error,
    LibEGrabber.CEGRABBER_INTERNAL_ERROR => _handle_internal_error,
    LibEGrabber.CEGRABBER_NOT_ALLOWED => _handle_not_allowed,
    LibEGrabber.CEGRABBER_STD_RUNTIME_ERROR => _handle_std_runtime_error,
    LibEGrabber.CEGRABBER_STD_LOGIC_ERROR => _handle_std_logic_error,
    LibEGrabber.CEGRABBER_STD_EXCEPTION => _handle_std_exception,
)
