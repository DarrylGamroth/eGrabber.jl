module ClSerial

export SerialRef, ClSerialError
export GetClsereglPath, GetErrorMessage, GetErrorText
export SerialInit, SerialClose, SerialRead, SerialReadEx, SerialWrite
export FlushInputBuffer, FlushPort
export GetManufacturerInfo, GetNumBytesAvail, GetNumSerialPorts
export GetSerialPortIdentifier, GetSupportedBaudRates, SetBaudRate

export CL_DLL_VERSION_NO_VERSION, CL_DLL_VERSION_1_0, CL_DLL_VERSION_1_1, CL_DLL_VERSION_2_0, CL_DLL_VERSION_2_1
export CL_BAUDRATE_9600, CL_BAUDRATE_19200, CL_BAUDRATE_38400, CL_BAUDRATE_57600
export CL_BAUDRATE_115200, CL_BAUDRATE_230400, CL_BAUDRATE_460800, CL_BAUDRATE_921600
export CL_BAUDRATES, CL_BAUDRATE_NAMES
export CL_ERR_NO_ERR, CL_ERR_BUFFER_TOO_SMALL, CL_ERR_MANU_DOES_NOT_EXIST, CL_ERR_PORT_IN_USE
export CL_ERR_TIMEOUT, CL_ERR_INVALID_INDEX, CL_ERR_INVALID_REFERENCE, CL_ERR_ERROR_NOT_FOUND
export CL_ERR_BAUD_RATE_NOT_SUPPORTED, CL_ERR_OUT_OF_MEMORY, CL_ERR_REGISTRY_KEY_NOT_FOUND
export CL_ERR_INVALID_PTR, CL_ERR_UNABLE_TO_LOAD_DLL, CL_ERR_FUNCTION_NOT_FOUND
export CLSEREGL_IO_ERROR, CLSEREGL_CREATE_NOTIFIER_FAILED, CLSEREGL_NOTIFIER_ERROR
export CLSEREGL_WAIT_FAILED, CLSEREGL_WAIT_ABORTED, CLSEREGL_INVALID_TIMEOUT, CLSEREGL_API_IN_USE

const SerialRef = Ptr{Cvoid}

const _clseregl_libname = if Sys.iswindows()
    "clseregl.dll"
elseif Sys.isapple()
    "libclseregl.dylib"
else
    "libclseregl.so"
end
const _egrabber_env = "EURESYS_EGRABBER_LIB64"
const _clserial_lock = ReentrantLock()

@inline function _locked_ccall(f::F) where {F}
    lock(_clserial_lock)
    try
        return f()
    finally
        unlock(_clserial_lock)
    end
end

# CL serial DLL versions
const CL_DLL_VERSION_NO_VERSION = 1
const CL_DLL_VERSION_1_0 = 2
const CL_DLL_VERSION_1_1 = 3
const CL_DLL_VERSION_2_0 = 4
const CL_DLL_VERSION_2_1 = 5

# Baud rates
const CL_BAUDRATE_9600 = 1
const CL_BAUDRATE_19200 = 2
const CL_BAUDRATE_38400 = 4
const CL_BAUDRATE_57600 = 8
const CL_BAUDRATE_115200 = 16
const CL_BAUDRATE_230400 = 32
const CL_BAUDRATE_460800 = 64
const CL_BAUDRATE_921600 = 128
const CL_BAUDRATES = (
    CL_BAUDRATE_9600,
    CL_BAUDRATE_19200,
    CL_BAUDRATE_38400,
    CL_BAUDRATE_57600,
    CL_BAUDRATE_115200,
    CL_BAUDRATE_230400,
    CL_BAUDRATE_460800,
    CL_BAUDRATE_921600,
)
const CL_BAUDRATE_NAMES = ("9600", "19200", "38400", "57600", "115200", "230400", "460800", "921600")

# CL serial error codes
const CL_ERR_NO_ERR = 0
const CL_ERR_BUFFER_TOO_SMALL = -10001
const CL_ERR_MANU_DOES_NOT_EXIST = -10002
const CL_ERR_PORT_IN_USE = -10003
const CL_ERR_TIMEOUT = -10004
const CL_ERR_INVALID_INDEX = -10005
const CL_ERR_INVALID_REFERENCE = -10006
const CL_ERR_ERROR_NOT_FOUND = -10007
const CL_ERR_BAUD_RATE_NOT_SUPPORTED = -10008
const CL_ERR_OUT_OF_MEMORY = -10009
const CL_ERR_REGISTRY_KEY_NOT_FOUND = -10010
const CL_ERR_INVALID_PTR = -10011
const CL_ERR_UNABLE_TO_LOAD_DLL = -10098
const CL_ERR_FUNCTION_NOT_FOUND = -10099

# clseregl-specific error codes
const CLSEREGL_IO_ERROR = -1
const CLSEREGL_CREATE_NOTIFIER_FAILED = -2
const CLSEREGL_NOTIFIER_ERROR = -3
const CLSEREGL_WAIT_FAILED = -4
const CLSEREGL_WAIT_ABORTED = -5
const CLSEREGL_INVALID_TIMEOUT = -6
const CLSEREGL_API_IN_USE = -7

const _CLSERIAL_ERRORS = Dict{Int32,String}(
    Int32(CL_ERR_NO_ERR) => "Function returned successfully.",
    Int32(CL_ERR_BUFFER_TOO_SMALL) => "User buffer not large enough to hold data.",
    Int32(CL_ERR_MANU_DOES_NOT_EXIST) => "The requested manufacturer library does not exist.",
    Int32(CL_ERR_PORT_IN_USE) => "Port is valid but cannot be opened because it is in use.",
    Int32(CL_ERR_TIMEOUT) => "Operation not completed within specified timeout period.",
    Int32(CL_ERR_INVALID_INDEX) => "Not a valid index.",
    Int32(CL_ERR_INVALID_REFERENCE) => "The serial reference is not valid.",
    Int32(CL_ERR_ERROR_NOT_FOUND) => "Could not find the error description for this error code.",
    Int32(CL_ERR_BAUD_RATE_NOT_SUPPORTED) => "Requested baud rate is not supported by this interface.",
    Int32(CL_ERR_OUT_OF_MEMORY) => "System is out of memory.",
    Int32(CL_ERR_REGISTRY_KEY_NOT_FOUND) => "The required Camera Link registry key was not found.",
    Int32(CL_ERR_INVALID_PTR) => "NULL pointer passed to function.",
    Int32(CL_ERR_UNABLE_TO_LOAD_DLL) => "The library could not be loaded.",
    Int32(CL_ERR_FUNCTION_NOT_FOUND) => "Function does not exist in the manufacturer library.",
    Int32(CLSEREGL_IO_ERROR) => "Internal error.",
    Int32(CLSEREGL_CREATE_NOTIFIER_FAILED) => "Create notifier failed.",
    Int32(CLSEREGL_NOTIFIER_ERROR) => "Notifier error.",
    Int32(CLSEREGL_WAIT_FAILED) => "Wait failed.",
    Int32(CLSEREGL_WAIT_ABORTED) => "Wait aborted.",
    Int32(CLSEREGL_INVALID_TIMEOUT) => "Invalid timeout parameter.",
    Int32(CLSEREGL_API_IN_USE) => "API in use.",
)

struct ClSerialError <: Exception
    status::Int32
    message::String
end

Base.showerror(io::IO, err::ClSerialError) = print(io, err.message)

@inline function _arch_dirname()
    if Sys.ARCH === :arm64 || Sys.ARCH === :aarch64
        return "aarch64"
    end
    return string(Sys.ARCH)
end

"""Resolve the clseregl shared-library path."""
function GetClsereglPath()
    env_path = Base.get(ENV, _egrabber_env, "")
    if !isempty(env_path)
        lib_dir = isdir(env_path) ? env_path : dirname(env_path)
        candidate = joinpath(lib_dir, _clseregl_libname)
        if isfile(candidate)
            return candidate
        end
    end

    if Sys.islinux()
        candidate = joinpath("/opt/euresys/egrabber/lib", _arch_dirname(), _clseregl_libname)
        if isfile(candidate)
            return candidate
        end

        candidate = joinpath("/opt/euresys/egrabber/lib", _clseregl_libname)
        if isfile(candidate)
            return candidate
        end
    end

    return _clseregl_libname
end

GetErrorMessage(error_code::Integer) = Base.get(_CLSERIAL_ERRORS, Int32(error_code), "Unknown error.")

function _latin1_string(data::AbstractVector{UInt8})
    io = IOBuffer()
    for b in data
        write(io, Char(UInt32(b)))
    end
    return String(take!(io))
end

function _latin1_bytes(data::AbstractString)
    out = UInt8[]
    sizehint!(out, ncodeunits(data))
    for ch in data
        code = UInt32(ch)
        code <= 0xff || throw(ArgumentError("String contains code points above U+00FF, cannot encode as latin-1."))
        push!(out, UInt8(code))
    end
    return out
end

function _trim_nul(data::Vector{UInt8}, used::Integer)
    n = clamp(Int(used), 0, length(data))
    last = n
    @inbounds for i in 1:n
        if data[i] == 0x00
            last = i - 1
            break
        end
    end
    return data[1:last]
end

function _check_status(status::Integer, op::AbstractString; allow_timeout::Bool=false)
    code = Int32(status)
    if code == CL_ERR_NO_ERR || (allow_timeout && code == CL_ERR_TIMEOUT)
        return code
    end
    msg = GetErrorMessage(code)
    throw(ClSerialError(code, string(op, " failed (", code, "): ", msg)))
end

function GetErrorText(error_code::Integer)
    buffer_size = Ref{Cint}(0)
    status = _locked_ccall() do
        ccall((:clGetErrorText, GetClsereglPath()), Cint,
            (Cint, Ptr{UInt8}, Ref{Cint}),
            Cint(error_code), C_NULL, buffer_size)
    end
    if status != CL_ERR_NO_ERR && status != CL_ERR_BUFFER_TOO_SMALL && status != CL_ERR_INVALID_PTR
        _check_status(status, "clGetErrorText")
    end

    n = max(Int(buffer_size[]), 1)
    data = Vector{UInt8}(undef, n)
    status = _locked_ccall() do
        ccall((:clGetErrorText, GetClsereglPath()), Cint,
            (Cint, Ptr{UInt8}, Ref{Cint}),
            Cint(error_code), pointer(data), buffer_size)
    end
    _check_status(status, "clGetErrorText")
    return _latin1_string(_trim_nul(data, buffer_size[]))
end

"""Initialize the serial port by index and return a handle."""
function SerialInit(serial_index::Integer)
    serial_ref = Ref{SerialRef}(C_NULL)
    status = _locked_ccall() do
        ccall((:clSerialInit, GetClsereglPath()), Cint,
            (Cint, Ref{SerialRef}),
            Cint(serial_index), serial_ref)
    end
    _check_status(status, "clSerialInit")
    return serial_ref[]
end

"""Close the serial handle."""
function SerialClose(serial_ref::SerialRef)
    status = _locked_ccall() do
        ccall((:clSerialClose, GetClsereglPath()), Cint,
            (SerialRef,), serial_ref)
    end
    _check_status(status, "clSerialClose")
    return nothing
end

"""Read up to `num_bytes` from the serial port with timeout in milliseconds."""
function SerialRead(serial_ref::SerialRef, num_bytes::Integer, serial_timeout::Integer)
    n = Int(num_bytes)
    n >= 0 || throw(ArgumentError("num_bytes must be >= 0."))
    data = Vector{UInt8}(undef, n)
    data_size = Ref{Cint}(Cint(n))
    ptr = n == 0 ? C_NULL : pointer(data)
    status = _locked_ccall() do
        ccall((:clSerialRead, GetClsereglPath()), Cint,
            (SerialRef, Ptr{UInt8}, Ref{Cint}, Cint),
            serial_ref, ptr, data_size, Cint(serial_timeout))
    end
    _check_status(status, "clSerialRead")
    return _latin1_string(_trim_nul(data, data_size[]))
end

"""Read up to `num_bytes` from the serial port; timeout is not treated as an error."""
function SerialReadEx(serial_ref::SerialRef, num_bytes::Integer, serial_timeout::Integer)
    n = Int(num_bytes)
    n >= 0 || throw(ArgumentError("num_bytes must be >= 0."))
    data = Vector{UInt8}(undef, n)
    data_size = Ref{Cint}(Cint(n))
    ptr = n == 0 ? C_NULL : pointer(data)
    status = _locked_ccall() do
        ccall((:clSerialReadEx, GetClsereglPath()), Cint,
            (SerialRef, Ptr{UInt8}, Ref{Cint}, Cint),
            serial_ref, ptr, data_size, Cint(serial_timeout))
    end
    _check_status(status, "clSerialReadEx"; allow_timeout=true)
    return _latin1_string(_trim_nul(data, data_size[]))
end

function _serial_write(serial_ref::SerialRef, data::Vector{UInt8}, serial_timeout::Integer)
    data_size = Ref{Cint}(Cint(length(data)))
    ptr = isempty(data) ? C_NULL : pointer(data)
    status = _locked_ccall() do
        ccall((:clSerialWrite, GetClsereglPath()), Cint,
            (SerialRef, Ptr{UInt8}, Ref{Cint}, Cint),
            serial_ref, ptr, data_size, Cint(serial_timeout))
    end
    _check_status(status, "clSerialWrite")
    return Int(data_size[])
end

"""Write bytes to the serial port and return the number of bytes written."""
function SerialWrite(serial_ref::SerialRef, data::AbstractVector{UInt8}, serial_timeout::Integer)
    return _serial_write(serial_ref, Vector{UInt8}(data), serial_timeout)
end

"""Write latin-1 encoded text to the serial port and return the number of bytes written."""
function SerialWrite(serial_ref::SerialRef, data::AbstractString, serial_timeout::Integer)
    return _serial_write(serial_ref, _latin1_bytes(data), serial_timeout)
end

"""Discard bytes currently buffered on the input side (deprecated in the underlying API)."""
function FlushInputBuffer(serial_ref::SerialRef)
    status = _locked_ccall() do
        ccall((:clFlushInputBuffer, GetClsereglPath()), Cint,
            (SerialRef,), serial_ref)
    end
    _check_status(status, "clFlushInputBuffer")
    return nothing
end

"""Discard bytes currently buffered on the input side."""
function FlushPort(serial_ref::SerialRef)
    status = _locked_ccall() do
        ccall((:clFlushPort, GetClsereglPath()), Cint,
            (SerialRef,), serial_ref)
    end
    _check_status(status, "clFlushPort")
    return nothing
end

"""Return `(manufacturer_name, version)` for the loaded clseregl library."""
function GetManufacturerInfo()
    buffer_size = Ref{Cint}(0)
    version = Ref{Cint}(0)
    status = _locked_ccall() do
        ccall((:clGetManufacturerInfo, GetClsereglPath()), Cint,
            (Ptr{UInt8}, Ref{Cint}, Ref{Cint}),
            C_NULL, buffer_size, version)
    end
    if status != CL_ERR_NO_ERR && status != CL_ERR_BUFFER_TOO_SMALL && status != CL_ERR_INVALID_PTR
        _check_status(status, "clGetManufacturerInfo")
    end

    n = max(Int(buffer_size[]), 1)
    data = Vector{UInt8}(undef, n)
    status = _locked_ccall() do
        ccall((:clGetManufacturerInfo, GetClsereglPath()), Cint,
            (Ptr{UInt8}, Ref{Cint}, Ref{Cint}),
            pointer(data), buffer_size, version)
    end
    _check_status(status, "clGetManufacturerInfo")
    return (_latin1_string(_trim_nul(data, buffer_size[])), Int(version[]))
end

"""Return number of unread bytes currently available on the serial port."""
function GetNumBytesAvail(serial_ref::SerialRef)
    out = Ref{Cint}(0)
    status = _locked_ccall() do
        ccall((:clGetNumBytesAvail, GetClsereglPath()), Cint,
            (SerialRef, Ref{Cint}),
            serial_ref, out)
    end
    _check_status(status, "clGetNumBytesAvail")
    return Int(out[])
end

"""Return the number of serial ports exposed by clseregl."""
function GetNumSerialPorts()
    out = Ref{Cint}(0)
    status = _locked_ccall() do
        ccall((:clGetNumSerialPorts, GetClsereglPath()), Cint,
            (Ref{Cint},),
            out)
    end
    _check_status(status, "clGetNumSerialPorts")
    return Int(out[])
end

"""Return a manufacturer-specific identifier for `serial_index`."""
function GetSerialPortIdentifier(serial_index::Integer)
    buffer_size = Ref{Cint}(0)
    status = _locked_ccall() do
        ccall((:clGetSerialPortIdentifier, GetClsereglPath()), Cint,
            (Cint, Ptr{UInt8}, Ref{Cint}),
            Cint(serial_index), C_NULL, buffer_size)
    end
    if status != CL_ERR_NO_ERR && status != CL_ERR_BUFFER_TOO_SMALL && status != CL_ERR_INVALID_PTR
        _check_status(status, "clGetSerialPortIdentifier")
    end

    n = max(Int(buffer_size[]), 1)
    data = Vector{UInt8}(undef, n)
    status = _locked_ccall() do
        ccall((:clGetSerialPortIdentifier, GetClsereglPath()), Cint,
            (Cint, Ptr{UInt8}, Ref{Cint}),
            Cint(serial_index), pointer(data), buffer_size)
    end
    _check_status(status, "clGetSerialPortIdentifier")
    return _latin1_string(_trim_nul(data, buffer_size[]))
end

"""Return bitfield of supported baud rates."""
function GetSupportedBaudRates(serial_ref::SerialRef)
    out = Ref{Cint}(0)
    status = _locked_ccall() do
        ccall((:clGetSupportedBaudRates, GetClsereglPath()), Cint,
            (SerialRef, Ref{Cint}),
            serial_ref, out)
    end
    _check_status(status, "clGetSupportedBaudRates")
    return Int(out[])
end

"""Set baud rate (use one of the `CL_BAUDRATE_*` constants)."""
function SetBaudRate(serial_ref::SerialRef, baud_rate::Integer)
    status = _locked_ccall() do
        ccall((:clSetBaudRate, GetClsereglPath()), Cint,
            (SerialRef, Cint),
            serial_ref, Cint(baud_rate))
    end
    _check_status(status, "clSetBaudRate")
    return nothing
end

end

const clserial = ClSerial

export ClSerial, clserial
