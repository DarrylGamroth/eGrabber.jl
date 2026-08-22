export Coaxlink, Grablink, Gigelink, Playlink
export EGrabberCameraInfo, EGrabberDiscovery, EGrabberInfo, EGrabber, Grabber, EGrabberGenICam
export AbstractCallbackModel, CallbackOnDemand, CallbackSingleThread
export callback_model
export SystemModule, InterfaceModule, DeviceModule, StreamModule, RemoteModule
export BufferIndexRange, NewBufferData, Buffer, BufferInfo, BufferInfoView, ConvertedBuffer
export buffer_index_at, get_buffer_info
export GenTLMemory, UserMemory, BusMemory, NvidiaRdmaMemory, DmaBufMemory, UserMemoryArray
export AbstractEGrabberMemory, memory_kind
export IoToolboxData, CicData, DataStreamData, BorrowedDataStreamData
export CxpInterfaceData, DeviceErrorData, CxpDeviceData, RemoteDeviceData
export pop!, pop, cancel_pop, bind!, grab!, push!, realloc_buffers, start!, stop!
export buffer_info, buffer_info!, buffer_ptr, buffer_size, buffer_line_pitch
export buffer_width, buffer_delivered_height, buffer_bits_per_pixel, buffer_pixel_format
export get_pixels, get_user_data, save_to_disk, convert
export announce_and_queue, flush_buffers, reset_buffer_queue, queue, revoke
export get_width, get_height, get_payload_size, get_pixel_format
export get_info, gc_read_port, gc_write_port, gc_read_port_value, gc_write_port_value, gc_read_port_string
export set!, execute!, attach_event!, invalidate!
export attach_event, invalidate
export attributes, features, features_of, categories, categories_of, enum_entries
export available, readable, writeable, implemented, command, done
export interfaces, source, xml, info, declared
export declare_integer, declare_float, declare_string, undeclare
export run_script, interrupt_script, memento, memento_wave_up, memento_wave_down, memento_wave_reset, memento_wave_value, memento_wave_no_value
export should_reannounce_buffers, should_realloc_buffers
export register_callback, enable_event, disable_event, flush_event, process_event
export try_process_event, cancel_event, get_pending_event_count, pop_one_of
export check_callback_error

import Base: convert, get, pop!, push!

abstract type AbstractModule end
abstract type AbstractGrabber end
abstract type AbstractEGrabberMemory end
abstract type AbstractCallbackModel end

"Callback delivery is driven synchronously by the application."
struct CallbackOnDemand <: AbstractCallbackModel end

"Callbacks are delivered sequentially by one eGrabber-owned thread."
struct CallbackSingleThread <: AbstractCallbackModel end

_callback_handle_type(::Type{CallbackOnDemand}) =
    LibEGrabber.Eur_EGrabber_CallbackOnDemand
_callback_handle_type(::Type{CallbackSingleThread}) =
    LibEGrabber.Eur_EGrabber_CallbackSingleThread

_callback_prefix(::Type{LibEGrabber.Eur_EGrabber_CallbackOnDemand}) = :euEGCOD_
_callback_prefix(::Type{LibEGrabber.Eur_EGrabber_CallbackSingleThread}) = :euEGST_

@inline @generated function _egcall(::Val{Name}, handle::Handle, args...) where {Name,Handle}
    prefix = _callback_prefix(Handle)
    function_name = Symbol(prefix, Name)
    isdefined(LibEGrabber, function_name) || error(
        "eGrabber callback model $(Handle) does not provide $(Name)",
    )
    function_ref = GlobalRef(LibEGrabber, function_name)
    arguments = [:(getfield(args, $index)) for index in eachindex(args)]
    return Expr(:call, function_ref, :handle, arguments...)
end

@inline @generated function _egcreate(
    ::Type{Model},
    ::Val{Name},
    args...,
) where {Model<:AbstractCallbackModel,Name}
    handle_type = _callback_handle_type(Model)
    prefix = _callback_prefix(handle_type)
    function_name = Symbol(prefix, Name)
    isdefined(LibEGrabber, function_name) || error(
        "eGrabber callback model $(Model) does not provide $(Name)",
    )
    function_ref = GlobalRef(LibEGrabber, function_name)
    arguments = [:(getfield(args, $index)) for index in eachindex(args)]
    return Expr(:call, function_ref, arguments...)
end

"""Return cti path to the Coaxlink producer."""
function Coaxlink()
    return _with_std_string() do str
        _check(LibEGrabber.euCoaxlink(str), "Coaxlink")
        _std_string_to_julia(str)
    end
end

"""Return cti path to the Grablink producer."""
function Grablink()
    return _with_std_string() do str
        _check(LibEGrabber.euGrablink(str), "Grablink")
        _std_string_to_julia(str)
    end
end

"""Return cti path to the Gigelink producer."""
function Gigelink()
    return _with_std_string() do str
        _check(LibEGrabber.euGigelink(str), "Gigelink")
        _std_string_to_julia(str)
    end
end

"""Return cti path to the Playlink producer."""
function Playlink()
    return _with_std_string() do str
        _check(LibEGrabber.euPlaylink(str), "Playlink")
        _std_string_to_julia(str)
    end
end

struct EGrabberInfoList
    discovery::EGrabberDiscovery
end

Base.length(list::EGrabberInfoList) = discovery_counts(list.discovery).egrabbers
Base.firstindex(::EGrabberInfoList) = 1
Base.lastindex(list::EGrabberInfoList) = length(list)

function Base.iterate(list::EGrabberInfoList, index::Int=1)
    index > length(list) && return nothing
    return (list[index], index + 1)
end

function Base.getindex(list::EGrabberInfoList, ix::Integer)
    1 <= ix <= length(list) || throw(BoundsError(list, ix))
    out = Ref{LibEGrabber.Eur_EGrabberInfo}()
    _check(LibEGrabber.euEurEGDiscovery_egrabbersFi(list.discovery.handle, Cint(ix - 1), out), "discovery.egrabbers")
    return _wrap_info(out[], list.discovery.gentl)
end

struct EGrabberCameraInfoList
    discovery::EGrabberDiscovery
end

Base.length(list::EGrabberCameraInfoList) = discovery_counts(list.discovery).cameras
Base.firstindex(::EGrabberCameraInfoList) = 1
Base.lastindex(list::EGrabberCameraInfoList) = length(list)

function Base.iterate(list::EGrabberCameraInfoList, index::Int=1)
    index > length(list) && return nothing
    return (list[index], index + 1)
end

function Base.getindex(list::EGrabberCameraInfoList, ix::Integer)
    1 <= ix <= length(list) || throw(BoundsError(list, ix))
    return EGrabberCameraInfo(list.discovery, ix)
end

function Base.getproperty(d::EGrabberDiscovery, name::Symbol)
    if name === :egrabbers
        return EGrabberInfoList(d)
    elseif name === :cameras
        return EGrabberCameraInfoList(d)
    end
    return getfield(d, name)
end

Base.propertynames(::EGrabberDiscovery, private::Bool=false) =
    private ? (:handle, :gentl, :egrabbers, :cameras) : (:egrabbers, :cameras)

"""Information about a discovered camera."""
mutable struct EGrabberCameraInfo
    handle::LibEGrabber.Eur_EGrabberCameraInfo
    gentl::EGenTL
end

function _create_camera_info(handle::LibEGrabber.Eur_EGrabberCameraInfo, gentl::EGenTL)
    obj = EGrabberCameraInfo(handle, gentl)
    finalizer(_finalize!, obj)
    return obj
end


function _finalize!(info::EGrabberCameraInfo)
    info.handle == C_NULL && return _ok_rc
    handle = info.handle
    info.handle = _null_pointer(typeof(handle))
    return LibEGrabber.euEurEGCameraInfo_destroy(handle)
end

function Base.close(info::EGrabberCameraInfo)
    _check(_finalize!(info), "EGrabberCameraInfo.destroy")
    return nothing
end

function EGrabberCameraInfo(discovery::EGrabberDiscovery, index::Integer; stream_index::Integer=1)
    index >= 1 || throw(ArgumentError("index must use Julia's 1-based indexing."))
    stream_index >= 1 || throw(ArgumentError("stream_index must use Julia's 1-based indexing."))
    out = Ref{LibEGrabber.Eur_EGrabberCameraInfo}()
    _check(LibEGrabber.euEurEGDiscovery_camerasFii(discovery.handle, Cint(index - 1), Cint(stream_index - 1), out), "discovery.cameras")
    return _create_camera_info(out[], discovery.gentl)
end

function EGrabberCameraInfo(discovery::EGrabberDiscovery, user_id::AbstractString; stream_index::Integer=1)
    stream_index >= 1 || throw(ArgumentError("stream_index must use Julia's 1-based indexing."))
    out = Ref{LibEGrabber.Eur_EGrabberCameraInfo}()
    _check(LibEGrabber.euEurEGDiscovery_camerasFccpi(discovery.handle, user_id, Cint(stream_index - 1), out), "discovery.cameras")
    return _create_camera_info(out[], discovery.gentl)
end

struct CameraGrabberList
    camera::EGrabberCameraInfo
end

function Base.length(list::CameraGrabberList)
    out = Ref{Csize_t}()
    _check(LibEGrabber.euEurEGCameraInfo_grabber_count(list.camera.handle, out), "camera.grabber_count")
    return Int(out[])
end

Base.firstindex(::CameraGrabberList) = 1
Base.lastindex(list::CameraGrabberList) = length(list)

function Base.iterate(list::CameraGrabberList, index::Int=1)
    index > length(list) && return nothing
    return (list[index], index + 1)
end

function Base.getindex(list::CameraGrabberList, ix::Integer)
    1 <= ix <= length(list) || throw(BoundsError(list, ix))
    out = Ref{LibEGrabber.Eur_EGrabberInfo}()
    _check(LibEGrabber.euEurEGCameraInfo_grabber_atFs(list.camera.handle, Csize_t(ix - 1), out), "camera.grabber_at")
    return _wrap_info(out[], list.camera.gentl)
end

function Base.getproperty(info::EGrabberCameraInfo, name::Symbol)
    if name === :grabbers
        return CameraGrabberList(info)
    elseif name === :script
        return _with_std_string() do str
            _check(LibEGrabber.euEurEGCameraInfo_get_script(info.handle, str), "camera.script")
            _std_string_to_julia(str)
        end
    end
    return getfield(info, name)
end

Base.propertynames(::EGrabberCameraInfo, private::Bool=false) =
    private ? (:handle, :gentl, :grabbers, :script) : (:grabbers, :script)

"""EGrabberInfo property accessors mirroring the Python API."""
function Base.getproperty(info::EGrabberInfo, name::Symbol)
    if name === :interface_index
        return _get_info_int(info, LibEGrabber.euEurEGInfo_get_interfaceIndex, "info.interfaceIndex") + 1
    elseif name === :device_index
        return _get_info_int(info, LibEGrabber.euEurEGInfo_get_deviceIndex, "info.deviceIndex") + 1
    elseif name === :stream_index
        return _get_info_int(info, LibEGrabber.euEurEGInfo_get_streamIndex, "info.streamIndex") + 1
    elseif name === :interface_id || name === :interfaceID
        return _get_info_string(info, LibEGrabber.euEurEGInfo_get_interfaceID, "info.interfaceID")
    elseif name === :device_id || name === :deviceID
        return _get_info_string(info, LibEGrabber.euEurEGInfo_get_deviceID, "info.deviceID")
    elseif name === :stream_id || name === :streamID
        return _get_info_string(info, LibEGrabber.euEurEGInfo_get_streamID, "info.streamID")
    elseif name === :device_vendor_name || name === :deviceVendorName
        return _get_info_string(info, LibEGrabber.euEurEGInfo_get_deviceVendorName, "info.deviceVendorName")
    elseif name === :device_model_name || name === :deviceModelName
        return _get_info_string(info, LibEGrabber.euEurEGInfo_get_deviceModelName, "info.deviceModelName")
    elseif name === :device_description || name === :deviceDescription
        return _get_info_string(info, LibEGrabber.euEurEGInfo_get_deviceDescription, "info.deviceDescription")
    elseif name === :stream_description || name === :streamDescription
        return _get_info_string(info, LibEGrabber.euEurEGInfo_get_streamDescription, "info.streamDescription")
    elseif name === :device_user_id || name === :deviceUserID
        return _get_info_string(info, LibEGrabber.euEurEGInfo_get_deviceUserID, "info.deviceUserID")
    elseif name === :device_serial_number || name === :deviceSerialNumber
        return _get_info_string(info, LibEGrabber.euEurEGInfo_get_deviceSerialNumber, "info.deviceSerialNumber")
    elseif name === :device_license_status || name === :deviceLicenseStatus
        return _get_info_string(info, LibEGrabber.euEurEGInfo_get_deviceLicenseStatus, "info.deviceLicenseStatus")
    elseif name === :tl_type || name === :tlType
        return _get_info_string(info, LibEGrabber.euEurEGInfo_get_tlType, "info.tlType")
    elseif name === :firmware_status || name === :firmwareStatus
        return _get_info_string(info, LibEGrabber.euEurEGInfo_get_firmwareStatus, "info.firmwareStatus")
    elseif name === :fan_status || name === :fanStatus
        return _get_info_string(info, LibEGrabber.euEurEGInfo_get_fanStatus, "info.fanStatus")
    elseif name === :license_status || name === :licenseStatus
        return _get_info_string(info, LibEGrabber.euEurEGInfo_get_licenseStatus, "info.licenseStatus")
    elseif name === :is_remote_available || name === :isRemoteAvailable
        return _get_info_bool(info, LibEGrabber.euEurEGInfo_get_isRemoteAvailable, "info.isRemoteAvailable")
    elseif name === :is_device_read_only || name === :isDeviceReadOnly
        return _get_info_bool(info, LibEGrabber.euEurEGInfo_get_isDeviceReadOnly, "info.isDeviceReadOnly")
    end
    return getfield(info, name)
end

const _EGRABBER_INFO_PROPERTIES = (
    :interface_index, :device_index, :stream_index, :interface_id, :device_id,
    :stream_id, :device_vendor_name, :device_model_name, :device_description,
    :stream_description, :device_user_id, :device_serial_number,
    :device_license_status, :tl_type, :firmware_status, :fan_status,
    :license_status, :is_remote_available, :is_device_read_only,
)

Base.propertynames(::EGrabberInfo, private::Bool=false) =
    private ? (:handle, :gentl, _EGRABBER_INFO_PROPERTIES...) : _EGRABBER_INFO_PROPERTIES

struct SystemModule{G<:AbstractGrabber} <: AbstractModule
    grabber::G
end

struct InterfaceModule{G<:AbstractGrabber} <: AbstractModule
    grabber::G
end

struct DeviceModule{G<:AbstractGrabber} <: AbstractModule
    grabber::G
end

struct StreamModule{G<:AbstractGrabber} <: AbstractModule
    grabber::G
end

struct RemoteModule{G<:AbstractGrabber} <: AbstractModule
    grabber::G
end

@inline function _get_string(::SystemModule, grabber, feature)
    return _with_std_string() do str
        _check(_egcall(Val(:getStringOSystemModuleFccp), grabber.handle, feature, str), "system.get")
        _std_string_to_julia(str)
    end
end

@inline function _get_string(::InterfaceModule, grabber, feature)
    return _with_std_string() do str
        _check(_egcall(Val(:getStringOInterfaceModuleFccp), grabber.handle, feature, str), "interface.get")
        _std_string_to_julia(str)
    end
end

@inline function _get_string(::DeviceModule, grabber, feature)
    return _with_std_string() do str
        _check(_egcall(Val(:getStringODeviceModuleFccp), grabber.handle, feature, str), "device.get")
        _std_string_to_julia(str)
    end
end

@inline function _get_string(::StreamModule, grabber, feature)
    return _with_std_string() do str
        _check(_egcall(Val(:getStringOStreamModuleFccp), grabber.handle, feature, str), "stream.get")
        _std_string_to_julia(str)
    end
end

@inline function _get_string(::RemoteModule, grabber, feature)
    return _with_std_string() do str
        _check(_egcall(Val(:getStringORemoteModuleFccp), grabber.handle, feature, str), "remote.get")
        _std_string_to_julia(str)
    end
end

@inline function _get_integer(::SystemModule, grabber, feature, out)
    _check(_egcall(Val(:getIntegerOSystemModuleFccp), grabber.handle, feature, out), "system.getInteger")
end

@inline function _get_integer(::InterfaceModule, grabber, feature, out)
    _check(_egcall(Val(:getIntegerOInterfaceModuleFccp), grabber.handle, feature, out), "interface.getInteger")
end

@inline function _get_integer(::DeviceModule, grabber, feature, out)
    _check(_egcall(Val(:getIntegerODeviceModuleFccp), grabber.handle, feature, out), "device.getInteger")
end

@inline function _get_integer(::StreamModule, grabber, feature, out)
    _check(_egcall(Val(:getIntegerOStreamModuleFccp), grabber.handle, feature, out), "stream.getInteger")
end

@inline function _get_integer(::RemoteModule, grabber, feature, out)
    _check(_egcall(Val(:getIntegerORemoteModuleFccp), grabber.handle, feature, out), "remote.getInteger")
end

@inline function _get_float(::SystemModule, grabber, feature, out)
    _check(_egcall(Val(:getFloatOSystemModuleFccp), grabber.handle, feature, out), "system.getFloat")
end

@inline function _get_float(::InterfaceModule, grabber, feature, out)
    _check(_egcall(Val(:getFloatOInterfaceModuleFccp), grabber.handle, feature, out), "interface.getFloat")
end

@inline function _get_float(::DeviceModule, grabber, feature, out)
    _check(_egcall(Val(:getFloatODeviceModuleFccp), grabber.handle, feature, out), "device.getFloat")
end

@inline function _get_float(::StreamModule, grabber, feature, out)
    _check(_egcall(Val(:getFloatOStreamModuleFccp), grabber.handle, feature, out), "stream.getFloat")
end

@inline function _get_float(::RemoteModule, grabber, feature, out)
    _check(_egcall(Val(:getFloatORemoteModuleFccp), grabber.handle, feature, out), "remote.getFloat")
end

@inline function _set_string(::SystemModule, grabber, feature, value)
    _check(_egcall(Val(:setStringOSystemModuleFccpccp), grabber.handle, feature, value), "system.set")
end

@inline function _set_string(::InterfaceModule, grabber, feature, value)
    _check(_egcall(Val(:setStringOInterfaceModuleFccpccp), grabber.handle, feature, value), "interface.set")
end

@inline function _set_string(::DeviceModule, grabber, feature, value)
    _check(_egcall(Val(:setStringODeviceModuleFccpccp), grabber.handle, feature, value), "device.set")
end

@inline function _set_string(::StreamModule, grabber, feature, value)
    _check(_egcall(Val(:setStringOStreamModuleFccpccp), grabber.handle, feature, value), "stream.set")
end

@inline function _set_string(::RemoteModule, grabber, feature, value)
    _check(_egcall(Val(:setStringORemoteModuleFccpccp), grabber.handle, feature, value), "remote.set")
end

@inline function _set_integer(::SystemModule, grabber, feature, value)
    _check(_egcall(Val(:setIntegerOSystemModuleFccpi64), grabber.handle, feature, Int64(value)), "system.setInteger")
end

@inline function _set_integer(::InterfaceModule, grabber, feature, value)
    _check(_egcall(Val(:setIntegerOInterfaceModuleFccpi64), grabber.handle, feature, Int64(value)), "interface.setInteger")
end

@inline function _set_integer(::DeviceModule, grabber, feature, value)
    _check(_egcall(Val(:setIntegerODeviceModuleFccpi64), grabber.handle, feature, Int64(value)), "device.setInteger")
end

@inline function _set_integer(::StreamModule, grabber, feature, value)
    _check(_egcall(Val(:setIntegerOStreamModuleFccpi64), grabber.handle, feature, Int64(value)), "stream.setInteger")
end

@inline function _set_integer(::RemoteModule, grabber, feature, value)
    _check(_egcall(Val(:setIntegerORemoteModuleFccpi64), grabber.handle, feature, Int64(value)), "remote.setInteger")
end

@inline function _set_float(::SystemModule, grabber, feature, value)
    _check(_egcall(Val(:setFloatOSystemModuleFccpd), grabber.handle, feature, Cdouble(value)), "system.setFloat")
end

@inline function _set_float(::InterfaceModule, grabber, feature, value)
    _check(_egcall(Val(:setFloatOInterfaceModuleFccpd), grabber.handle, feature, Cdouble(value)), "interface.setFloat")
end

@inline function _set_float(::DeviceModule, grabber, feature, value)
    _check(_egcall(Val(:setFloatODeviceModuleFccpd), grabber.handle, feature, Cdouble(value)), "device.setFloat")
end

@inline function _set_float(::StreamModule, grabber, feature, value)
    _check(_egcall(Val(:setFloatOStreamModuleFccpd), grabber.handle, feature, Cdouble(value)), "stream.setFloat")
end

@inline function _set_float(::RemoteModule, grabber, feature, value)
    _check(_egcall(Val(:setFloatORemoteModuleFccpd), grabber.handle, feature, Cdouble(value)), "remote.setFloat")
end

@inline function _get_string_list(::SystemModule, grabber, feature, vec)
    _check(_egcall(Val(:getStringListOSystemModuleFccp), grabber.handle, feature, vec), "system.getStringList")
end

@inline function _get_string_list(::InterfaceModule, grabber, feature, vec)
    _check(_egcall(Val(:getStringListOInterfaceModuleFccp), grabber.handle, feature, vec), "interface.getStringList")
end

@inline function _get_string_list(::DeviceModule, grabber, feature, vec)
    _check(_egcall(Val(:getStringListODeviceModuleFccp), grabber.handle, feature, vec), "device.getStringList")
end

@inline function _get_string_list(::StreamModule, grabber, feature, vec)
    _check(_egcall(Val(:getStringListOStreamModuleFccp), grabber.handle, feature, vec), "stream.getStringList")
end

@inline function _get_string_list(::RemoteModule, grabber, feature, vec)
    _check(_egcall(Val(:getStringListORemoteModuleFccp), grabber.handle, feature, vec), "remote.getStringList")
end

@inline function _get_register(::SystemModule, grabber, feature, data)
    _check(_egcall(Val(:getRegisterOSystemModuleFccpvps), grabber.handle, feature, pointer(data), Csize_t(length(data))), "system.getRegister")
end

@inline function _get_register(::InterfaceModule, grabber, feature, data)
    _check(_egcall(Val(:getRegisterOInterfaceModuleFccpvps), grabber.handle, feature, pointer(data), Csize_t(length(data))), "interface.getRegister")
end

@inline function _get_register(::DeviceModule, grabber, feature, data)
    _check(_egcall(Val(:getRegisterODeviceModuleFccpvps), grabber.handle, feature, pointer(data), Csize_t(length(data))), "device.getRegister")
end

@inline function _get_register(::StreamModule, grabber, feature, data)
    _check(_egcall(Val(:getRegisterOStreamModuleFccpvps), grabber.handle, feature, pointer(data), Csize_t(length(data))), "stream.getRegister")
end

@inline function _get_register(::RemoteModule, grabber, feature, data)
    _check(_egcall(Val(:getRegisterORemoteModuleFccpvps), grabber.handle, feature, pointer(data), Csize_t(length(data))), "remote.getRegister")
end

@inline function _set_register(::SystemModule, grabber, feature, value)
    _check(_egcall(Val(:setRegisterOSystemModuleFccpvps), grabber.handle, feature, pointer(value), Csize_t(length(value))), "system.setRegister")
end

@inline function _set_register(::InterfaceModule, grabber, feature, value)
    _check(_egcall(Val(:setRegisterOInterfaceModuleFccpvps), grabber.handle, feature, pointer(value), Csize_t(length(value))), "interface.setRegister")
end

@inline function _set_register(::DeviceModule, grabber, feature, value)
    _check(_egcall(Val(:setRegisterODeviceModuleFccpvps), grabber.handle, feature, pointer(value), Csize_t(length(value))), "device.setRegister")
end

@inline function _set_register(::StreamModule, grabber, feature, value)
    _check(_egcall(Val(:setRegisterOStreamModuleFccpvps), grabber.handle, feature, pointer(value), Csize_t(length(value))), "stream.setRegister")
end

@inline function _set_register(::RemoteModule, grabber, feature, value)
    _check(_egcall(Val(:setRegisterORemoteModuleFccpvps), grabber.handle, feature, pointer(value), Csize_t(length(value))), "remote.setRegister")
end

@inline function _execute_feature(::SystemModule, grabber, feature)
    _check(_egcall(Val(:executeOSystemModuleFccp), grabber.handle, feature), "system.execute")
end

@inline function _execute_feature(::InterfaceModule, grabber, feature)
    _check(_egcall(Val(:executeOInterfaceModuleFccp), grabber.handle, feature), "interface.execute")
end

@inline function _execute_feature(::DeviceModule, grabber, feature)
    _check(_egcall(Val(:executeODeviceModuleFccp), grabber.handle, feature), "device.execute")
end

@inline function _execute_feature(::StreamModule, grabber, feature)
    _check(_egcall(Val(:executeOStreamModuleFccp), grabber.handle, feature), "stream.execute")
end

@inline function _execute_feature(::RemoteModule, grabber, feature)
    _check(_egcall(Val(:executeORemoteModuleFccp), grabber.handle, feature), "remote.execute")
end

@inline function _attach_event(::SystemModule, grabber, event_id, buffer, size)
    _check(_egcall(Val(:attachEventOSystemModuleFu64vps), grabber.handle, UInt64(event_id), buffer, Csize_t(size)), "system.attachEvent")
end

@inline function _attach_event(::InterfaceModule, grabber, event_id, buffer, size)
    _check(_egcall(Val(:attachEventOInterfaceModuleFu64vps), grabber.handle, UInt64(event_id), buffer, Csize_t(size)), "interface.attachEvent")
end

@inline function _attach_event(::DeviceModule, grabber, event_id, buffer, size)
    _check(_egcall(Val(:attachEventODeviceModuleFu64vps), grabber.handle, UInt64(event_id), buffer, Csize_t(size)), "device.attachEvent")
end

@inline function _attach_event(::StreamModule, grabber, event_id, buffer, size)
    _check(_egcall(Val(:attachEventOStreamModuleFu64vps), grabber.handle, UInt64(event_id), buffer, Csize_t(size)), "stream.attachEvent")
end

@inline function _attach_event(::RemoteModule, grabber, event_id, buffer, size)
    _check(_egcall(Val(:attachEventORemoteModuleFu64vps), grabber.handle, UInt64(event_id), buffer, Csize_t(size)), "remote.attachEvent")
end

@inline function _invalidate_feature(::SystemModule, grabber, feature)
    _check(_egcall(Val(:invalidateOSystemModuleFccp), grabber.handle, feature), "system.invalidate")
end

@inline function _invalidate_feature(::InterfaceModule, grabber, feature)
    _check(_egcall(Val(:invalidateOInterfaceModuleFccp), grabber.handle, feature), "interface.invalidate")
end

@inline function _invalidate_feature(::DeviceModule, grabber, feature)
    _check(_egcall(Val(:invalidateODeviceModuleFccp), grabber.handle, feature), "device.invalidate")
end

@inline function _invalidate_feature(::StreamModule, grabber, feature)
    _check(_egcall(Val(:invalidateOStreamModuleFccp), grabber.handle, feature), "stream.invalidate")
end

@inline function _invalidate_feature(::RemoteModule, grabber, feature)
    _check(_egcall(Val(:invalidateORemoteModuleFccp), grabber.handle, feature), "remote.invalidate")
end

@inline function _get_info_command_datatype(::SystemModule, grabber, cmd, info)
    _check(_egcall(Val(:getInfoA_CINFOOSystemModuleFi32), grabber.handle, Cint(cmd), info), "system.getInfo")
end

@inline function _get_info_command_datatype(::InterfaceModule, grabber, cmd, info)
    _check(_egcall(Val(:getInfoA_CINFOOInterfaceModuleFi32), grabber.handle, Cint(cmd), info), "interface.getInfo")
end

@inline function _get_info_command_datatype(::DeviceModule, grabber, cmd, info)
    _check(_egcall(Val(:getInfoA_CINFOODeviceModuleFi32), grabber.handle, Cint(cmd), info), "device.getInfo")
end

@inline function _get_info_command_datatype(::StreamModule, grabber, cmd, info)
    _check(_egcall(Val(:getInfoA_CINFOOStreamModuleFi32), grabber.handle, Cint(cmd), info), "stream.getInfo")
end

@inline function _get_info_string(::SystemModule, grabber, cmd, str)
    _check(_egcall(Val(:getInfoASsOSystemModuleFi32), grabber.handle, Cint(cmd), str), "system.getInfoString")
end

@inline function _get_info_string(::InterfaceModule, grabber, cmd, str)
    _check(_egcall(Val(:getInfoASsOInterfaceModuleFi32), grabber.handle, Cint(cmd), str), "interface.getInfoString")
end

@inline function _get_info_string(::DeviceModule, grabber, cmd, str)
    _check(_egcall(Val(:getInfoASsODeviceModuleFi32), grabber.handle, Cint(cmd), str), "device.getInfoString")
end

@inline function _get_info_string(::StreamModule, grabber, cmd, str)
    _check(_egcall(Val(:getInfoASsOStreamModuleFi32), grabber.handle, Cint(cmd), str), "stream.getInfoString")
end

@inline function _get_info_string_list(::SystemModule, grabber, cmd, vec)
    _check(_egcall(Val(:getInfoASv_std_stringOSystemModuleFi32), grabber.handle, Cint(cmd), vec), "system.getInfoStringList")
end

@inline function _get_info_string_list(::InterfaceModule, grabber, cmd, vec)
    _check(_egcall(Val(:getInfoASv_std_stringOInterfaceModuleFi32), grabber.handle, Cint(cmd), vec), "interface.getInfoStringList")
end

@inline function _get_info_string_list(::DeviceModule, grabber, cmd, vec)
    _check(_egcall(Val(:getInfoASv_std_stringODeviceModuleFi32), grabber.handle, Cint(cmd), vec), "device.getInfoStringList")
end

@inline function _get_info_string_list(::StreamModule, grabber, cmd, vec)
    _check(_egcall(Val(:getInfoASv_std_stringOStreamModuleFi32), grabber.handle, Cint(cmd), vec), "stream.getInfoStringList")
end

@inline function _get_info_buffer(::SystemModule, grabber, cmd, vec)
    _check(_egcall(Val(:getInfoASvcOSystemModuleFi32), grabber.handle, Cint(cmd), vec), "system.getInfoBuffer")
end

@inline function _get_info_buffer(::InterfaceModule, grabber, cmd, vec)
    _check(_egcall(Val(:getInfoASvcOInterfaceModuleFi32), grabber.handle, Cint(cmd), vec), "interface.getInfoBuffer")
end

@inline function _get_info_buffer(::DeviceModule, grabber, cmd, vec)
    _check(_egcall(Val(:getInfoASvcODeviceModuleFi32), grabber.handle, Cint(cmd), vec), "device.getInfoBuffer")
end

@inline function _get_info_buffer(::StreamModule, grabber, cmd, vec)
    _check(_egcall(Val(:getInfoASvcOStreamModuleFi32), grabber.handle, Cint(cmd), vec), "stream.getInfoBuffer")
end

@inline function _get_info_bool(::SystemModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAb8OSystemModuleFi32), grabber.handle, Cint(cmd), out), "system.getInfoBool")
end

@inline function _get_info_bool(::InterfaceModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAb8OInterfaceModuleFi32), grabber.handle, Cint(cmd), out), "interface.getInfoBool")
end

@inline function _get_info_bool(::DeviceModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAb8ODeviceModuleFi32), grabber.handle, Cint(cmd), out), "device.getInfoBool")
end

@inline function _get_info_bool(::StreamModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAb8OStreamModuleFi32), grabber.handle, Cint(cmd), out), "stream.getInfoBool")
end

@inline function _get_info_sizet(::SystemModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAsOSystemModuleFi32), grabber.handle, Cint(cmd), out), "system.getInfoSize")
end

@inline function _get_info_sizet(::InterfaceModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAsOInterfaceModuleFi32), grabber.handle, Cint(cmd), out), "interface.getInfoSize")
end

@inline function _get_info_sizet(::DeviceModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAsODeviceModuleFi32), grabber.handle, Cint(cmd), out), "device.getInfoSize")
end

@inline function _get_info_sizet(::StreamModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAsOStreamModuleFi32), grabber.handle, Cint(cmd), out), "stream.getInfoSize")
end

@inline function _get_info_int16(::SystemModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAi16OSystemModuleFi32), grabber.handle, Cint(cmd), out), "system.getInfoInt16")
end

@inline function _get_info_int16(::InterfaceModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAi16OInterfaceModuleFi32), grabber.handle, Cint(cmd), out), "interface.getInfoInt16")
end

@inline function _get_info_int16(::DeviceModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAi16ODeviceModuleFi32), grabber.handle, Cint(cmd), out), "device.getInfoInt16")
end

@inline function _get_info_int16(::StreamModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAi16OStreamModuleFi32), grabber.handle, Cint(cmd), out), "stream.getInfoInt16")
end

@inline function _get_info_int8(::SystemModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAi8OSystemModuleFi32), grabber.handle, Cint(cmd), out), "system.getInfoInt8")
end

@inline function _get_info_int8(::InterfaceModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAi8OInterfaceModuleFi32), grabber.handle, Cint(cmd), out), "interface.getInfoInt8")
end

@inline function _get_info_int8(::DeviceModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAi8ODeviceModuleFi32), grabber.handle, Cint(cmd), out), "device.getInfoInt8")
end

@inline function _get_info_int8(::StreamModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAi8OStreamModuleFi32), grabber.handle, Cint(cmd), out), "stream.getInfoInt8")
end

@inline function _get_info_int32(::SystemModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAi32OSystemModuleFi32), grabber.handle, Cint(cmd), out), "system.getInfoInt32")
end

@inline function _get_info_int32(::InterfaceModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAi32OInterfaceModuleFi32), grabber.handle, Cint(cmd), out), "interface.getInfoInt32")
end

@inline function _get_info_int32(::DeviceModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAi32ODeviceModuleFi32), grabber.handle, Cint(cmd), out), "device.getInfoInt32")
end

@inline function _get_info_int32(::StreamModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAi32OStreamModuleFi32), grabber.handle, Cint(cmd), out), "stream.getInfoInt32")
end

@inline function _get_info_int64(::SystemModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAi64OSystemModuleFi32), grabber.handle, Cint(cmd), out), "system.getInfoInt64")
end

@inline function _get_info_int64(::InterfaceModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAi64OInterfaceModuleFi32), grabber.handle, Cint(cmd), out), "interface.getInfoInt64")
end

@inline function _get_info_int64(::DeviceModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAi64ODeviceModuleFi32), grabber.handle, Cint(cmd), out), "device.getInfoInt64")
end

@inline function _get_info_int64(::StreamModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAi64OStreamModuleFi32), grabber.handle, Cint(cmd), out), "stream.getInfoInt64")
end

@inline function _get_info_uint16(::SystemModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAu16OSystemModuleFi32), grabber.handle, Cint(cmd), out), "system.getInfoUInt16")
end

@inline function _get_info_uint16(::InterfaceModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAu16OInterfaceModuleFi32), grabber.handle, Cint(cmd), out), "interface.getInfoUInt16")
end

@inline function _get_info_uint16(::DeviceModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAu16ODeviceModuleFi32), grabber.handle, Cint(cmd), out), "device.getInfoUInt16")
end

@inline function _get_info_uint16(::StreamModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAu16OStreamModuleFi32), grabber.handle, Cint(cmd), out), "stream.getInfoUInt16")
end

@inline function _get_info_uint32(::SystemModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAu32OSystemModuleFi32), grabber.handle, Cint(cmd), out), "system.getInfoUInt32")
end

@inline function _get_info_uint32(::InterfaceModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAu32OInterfaceModuleFi32), grabber.handle, Cint(cmd), out), "interface.getInfoUInt32")
end

@inline function _get_info_uint32(::DeviceModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAu32ODeviceModuleFi32), grabber.handle, Cint(cmd), out), "device.getInfoUInt32")
end

@inline function _get_info_uint32(::StreamModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAu32OStreamModuleFi32), grabber.handle, Cint(cmd), out), "stream.getInfoUInt32")
end

@inline function _get_info_uint8(::SystemModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAu8OSystemModuleFi32), grabber.handle, Cint(cmd), out), "system.getInfoUInt8")
end

@inline function _get_info_uint8(::InterfaceModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAu8OInterfaceModuleFi32), grabber.handle, Cint(cmd), out), "interface.getInfoUInt8")
end

@inline function _get_info_uint8(::DeviceModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAu8ODeviceModuleFi32), grabber.handle, Cint(cmd), out), "device.getInfoUInt8")
end

@inline function _get_info_uint8(::StreamModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAu8OStreamModuleFi32), grabber.handle, Cint(cmd), out), "stream.getInfoUInt8")
end

@inline function _get_info_uint64(::SystemModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAu64OSystemModuleFi32), grabber.handle, Cint(cmd), out), "system.getInfoUInt64")
end

@inline function _get_info_uint64(::InterfaceModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAu64OInterfaceModuleFi32), grabber.handle, Cint(cmd), out), "interface.getInfoUInt64")
end

@inline function _get_info_uint64(::DeviceModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAu64ODeviceModuleFi32), grabber.handle, Cint(cmd), out), "device.getInfoUInt64")
end

@inline function _get_info_uint64(::StreamModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAu64OStreamModuleFi32), grabber.handle, Cint(cmd), out), "stream.getInfoUInt64")
end

@inline function _get_info_float64(::SystemModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAdOSystemModuleFi32), grabber.handle, Cint(cmd), out), "system.getInfoFloat64")
end

@inline function _get_info_float64(::InterfaceModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAdOInterfaceModuleFi32), grabber.handle, Cint(cmd), out), "interface.getInfoFloat64")
end

@inline function _get_info_float64(::DeviceModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAdODeviceModuleFi32), grabber.handle, Cint(cmd), out), "device.getInfoFloat64")
end

@inline function _get_info_float64(::StreamModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAdOStreamModuleFi32), grabber.handle, Cint(cmd), out), "stream.getInfoFloat64")
end

@inline function _get_info_ptr(::SystemModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAvptrOSystemModuleFi32), grabber.handle, Cint(cmd), out), "system.getInfoPtr")
end

@inline function _get_info_ptr(::InterfaceModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAvptrOInterfaceModuleFi32), grabber.handle, Cint(cmd), out), "interface.getInfoPtr")
end

@inline function _get_info_ptr(::DeviceModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAvptrODeviceModuleFi32), grabber.handle, Cint(cmd), out), "device.getInfoPtr")
end

@inline function _get_info_ptr(::StreamModule, grabber, cmd, out)
    _check(_egcall(Val(:getInfoAvptrOStreamModuleFi32), grabber.handle, Cint(cmd), out), "stream.getInfoPtr")
end

@inline function _gc_read_port(::SystemModule, grabber, address, size, vec)
    _check(_egcall(Val(:gcReadPortOSystemModuleFu64s), grabber.handle, UInt64(address), Csize_t(size), vec), "system.gcReadPort")
end

@inline function _gc_read_port(::InterfaceModule, grabber, address, size, vec)
    _check(_egcall(Val(:gcReadPortOInterfaceModuleFu64s), grabber.handle, UInt64(address), Csize_t(size), vec), "interface.gcReadPort")
end

@inline function _gc_read_port(::DeviceModule, grabber, address, size, vec)
    _check(_egcall(Val(:gcReadPortODeviceModuleFu64s), grabber.handle, UInt64(address), Csize_t(size), vec), "device.gcReadPort")
end

@inline function _gc_read_port(::StreamModule, grabber, address, size, vec)
    _check(_egcall(Val(:gcReadPortOStreamModuleFu64s), grabber.handle, UInt64(address), Csize_t(size), vec), "stream.gcReadPort")
end

@inline function _gc_read_port(::RemoteModule, grabber, address, size, vec)
    _check(_egcall(Val(:gcReadPortORemoteModuleFu64s), grabber.handle, UInt64(address), Csize_t(size), vec), "remote.gcReadPort")
end

@inline function _gc_write_port(::SystemModule, grabber, address, vec)
    _check(_egcall(Val(:gcWritePortOSystemModuleFu64Svc), grabber.handle, UInt64(address), vec), "system.gcWritePort")
end

@inline function _gc_write_port(::InterfaceModule, grabber, address, vec)
    _check(_egcall(Val(:gcWritePortOInterfaceModuleFu64Svc), grabber.handle, UInt64(address), vec), "interface.gcWritePort")
end

@inline function _gc_write_port(::DeviceModule, grabber, address, vec)
    _check(_egcall(Val(:gcWritePortODeviceModuleFu64Svc), grabber.handle, UInt64(address), vec), "device.gcWritePort")
end

@inline function _gc_write_port(::StreamModule, grabber, address, vec)
    _check(_egcall(Val(:gcWritePortOStreamModuleFu64Svc), grabber.handle, UInt64(address), vec), "stream.gcWritePort")
end

@inline function _gc_write_port(::RemoteModule, grabber, address, vec)
    _check(_egcall(Val(:gcWritePortORemoteModuleFu64Svc), grabber.handle, UInt64(address), vec), "remote.gcWritePort")
end

@inline function _gc_read_port_value_bool(::SystemModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAb8OSystemModuleFu64), grabber.handle, UInt64(address), out), "system.gcReadPortValueBool")
end

@inline function _gc_read_port_value_bool(::InterfaceModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAb8OInterfaceModuleFu64), grabber.handle, UInt64(address), out), "interface.gcReadPortValueBool")
end

@inline function _gc_read_port_value_bool(::DeviceModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAb8ODeviceModuleFu64), grabber.handle, UInt64(address), out), "device.gcReadPortValueBool")
end

@inline function _gc_read_port_value_bool(::StreamModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAb8OStreamModuleFu64), grabber.handle, UInt64(address), out), "stream.gcReadPortValueBool")
end

@inline function _gc_read_port_value_bool(::RemoteModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAb8ORemoteModuleFu64), grabber.handle, UInt64(address), out), "remote.gcReadPortValueBool")
end

@inline function _gc_read_port_value_int64(::SystemModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAi64OSystemModuleFu64), grabber.handle, UInt64(address), out), "system.gcReadPortValueInt64")
end

@inline function _gc_read_port_value_int64(::InterfaceModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAi64OInterfaceModuleFu64), grabber.handle, UInt64(address), out), "interface.gcReadPortValueInt64")
end

@inline function _gc_read_port_value_int64(::DeviceModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAi64ODeviceModuleFu64), grabber.handle, UInt64(address), out), "device.gcReadPortValueInt64")
end

@inline function _gc_read_port_value_int64(::StreamModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAi64OStreamModuleFu64), grabber.handle, UInt64(address), out), "stream.gcReadPortValueInt64")
end

@inline function _gc_read_port_value_int64(::RemoteModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAi64ORemoteModuleFu64), grabber.handle, UInt64(address), out), "remote.gcReadPortValueInt64")
end

@inline function _gc_read_port_value_int32(::SystemModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAi32OSystemModuleFu64), grabber.handle, UInt64(address), out), "system.gcReadPortValueInt32")
end

@inline function _gc_read_port_value_int32(::InterfaceModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAi32OInterfaceModuleFu64), grabber.handle, UInt64(address), out), "interface.gcReadPortValueInt32")
end

@inline function _gc_read_port_value_int32(::DeviceModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAi32ODeviceModuleFu64), grabber.handle, UInt64(address), out), "device.gcReadPortValueInt32")
end

@inline function _gc_read_port_value_int32(::StreamModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAi32OStreamModuleFu64), grabber.handle, UInt64(address), out), "stream.gcReadPortValueInt32")
end

@inline function _gc_read_port_value_int32(::RemoteModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAi32ORemoteModuleFu64), grabber.handle, UInt64(address), out), "remote.gcReadPortValueInt32")
end

@inline function _gc_read_port_value_int16(::SystemModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAi16OSystemModuleFu64), grabber.handle, UInt64(address), out), "system.gcReadPortValueInt16")
end

@inline function _gc_read_port_value_int16(::InterfaceModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAi16OInterfaceModuleFu64), grabber.handle, UInt64(address), out), "interface.gcReadPortValueInt16")
end

@inline function _gc_read_port_value_int16(::DeviceModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAi16ODeviceModuleFu64), grabber.handle, UInt64(address), out), "device.gcReadPortValueInt16")
end

@inline function _gc_read_port_value_int16(::StreamModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAi16OStreamModuleFu64), grabber.handle, UInt64(address), out), "stream.gcReadPortValueInt16")
end

@inline function _gc_read_port_value_int16(::RemoteModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAi16ORemoteModuleFu64), grabber.handle, UInt64(address), out), "remote.gcReadPortValueInt16")
end

@inline function _gc_read_port_value_int8(::SystemModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAi8OSystemModuleFu64), grabber.handle, UInt64(address), out), "system.gcReadPortValueInt8")
end

@inline function _gc_read_port_value_int8(::InterfaceModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAi8OInterfaceModuleFu64), grabber.handle, UInt64(address), out), "interface.gcReadPortValueInt8")
end

@inline function _gc_read_port_value_int8(::DeviceModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAi8ODeviceModuleFu64), grabber.handle, UInt64(address), out), "device.gcReadPortValueInt8")
end

@inline function _gc_read_port_value_int8(::StreamModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAi8OStreamModuleFu64), grabber.handle, UInt64(address), out), "stream.gcReadPortValueInt8")
end

@inline function _gc_read_port_value_int8(::RemoteModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAi8ORemoteModuleFu64), grabber.handle, UInt64(address), out), "remote.gcReadPortValueInt8")
end

@inline function _gc_read_port_value_uint64(::SystemModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAu64OSystemModuleFu64), grabber.handle, UInt64(address), out), "system.gcReadPortValueUInt64")
end

@inline function _gc_read_port_value_uint64(::InterfaceModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAu64OInterfaceModuleFu64), grabber.handle, UInt64(address), out), "interface.gcReadPortValueUInt64")
end

@inline function _gc_read_port_value_uint64(::DeviceModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAu64ODeviceModuleFu64), grabber.handle, UInt64(address), out), "device.gcReadPortValueUInt64")
end

@inline function _gc_read_port_value_uint64(::StreamModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAu64OStreamModuleFu64), grabber.handle, UInt64(address), out), "stream.gcReadPortValueUInt64")
end

@inline function _gc_read_port_value_uint64(::RemoteModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAu64ORemoteModuleFu64), grabber.handle, UInt64(address), out), "remote.gcReadPortValueUInt64")
end

@inline function _gc_read_port_value_uint32(::SystemModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAu32OSystemModuleFu64), grabber.handle, UInt64(address), out), "system.gcReadPortValueUInt32")
end

@inline function _gc_read_port_value_uint32(::InterfaceModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAu32OInterfaceModuleFu64), grabber.handle, UInt64(address), out), "interface.gcReadPortValueUInt32")
end

@inline function _gc_read_port_value_uint32(::DeviceModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAu32ODeviceModuleFu64), grabber.handle, UInt64(address), out), "device.gcReadPortValueUInt32")
end

@inline function _gc_read_port_value_uint32(::StreamModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAu32OStreamModuleFu64), grabber.handle, UInt64(address), out), "stream.gcReadPortValueUInt32")
end

@inline function _gc_read_port_value_uint32(::RemoteModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAu32ORemoteModuleFu64), grabber.handle, UInt64(address), out), "remote.gcReadPortValueUInt32")
end

@inline function _gc_read_port_value_uint16(::SystemModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAu16OSystemModuleFu64), grabber.handle, UInt64(address), out), "system.gcReadPortValueUInt16")
end

@inline function _gc_read_port_value_uint16(::InterfaceModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAu16OInterfaceModuleFu64), grabber.handle, UInt64(address), out), "interface.gcReadPortValueUInt16")
end

@inline function _gc_read_port_value_uint16(::DeviceModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAu16ODeviceModuleFu64), grabber.handle, UInt64(address), out), "device.gcReadPortValueUInt16")
end

@inline function _gc_read_port_value_uint16(::StreamModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAu16OStreamModuleFu64), grabber.handle, UInt64(address), out), "stream.gcReadPortValueUInt16")
end

@inline function _gc_read_port_value_uint16(::RemoteModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAu16ORemoteModuleFu64), grabber.handle, UInt64(address), out), "remote.gcReadPortValueUInt16")
end

@inline function _gc_read_port_value_uint8(::SystemModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAu8OSystemModuleFu64), grabber.handle, UInt64(address), out), "system.gcReadPortValueUInt8")
end

@inline function _gc_read_port_value_uint8(::InterfaceModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAu8OInterfaceModuleFu64), grabber.handle, UInt64(address), out), "interface.gcReadPortValueUInt8")
end

@inline function _gc_read_port_value_uint8(::DeviceModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAu8ODeviceModuleFu64), grabber.handle, UInt64(address), out), "device.gcReadPortValueUInt8")
end

@inline function _gc_read_port_value_uint8(::StreamModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAu8OStreamModuleFu64), grabber.handle, UInt64(address), out), "stream.gcReadPortValueUInt8")
end

@inline function _gc_read_port_value_uint8(::RemoteModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAu8ORemoteModuleFu64), grabber.handle, UInt64(address), out), "remote.gcReadPortValueUInt8")
end

@inline function _gc_read_port_value_float64(::SystemModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAdOSystemModuleFu64), grabber.handle, UInt64(address), out), "system.gcReadPortValueFloat64")
end

@inline function _gc_read_port_value_float64(::InterfaceModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAdOInterfaceModuleFu64), grabber.handle, UInt64(address), out), "interface.gcReadPortValueFloat64")
end

@inline function _gc_read_port_value_float64(::DeviceModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAdODeviceModuleFu64), grabber.handle, UInt64(address), out), "device.gcReadPortValueFloat64")
end

@inline function _gc_read_port_value_float64(::StreamModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAdOStreamModuleFu64), grabber.handle, UInt64(address), out), "stream.gcReadPortValueFloat64")
end

@inline function _gc_read_port_value_float64(::RemoteModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAdORemoteModuleFu64), grabber.handle, UInt64(address), out), "remote.gcReadPortValueFloat64")
end

@inline function _gc_read_port_value_float32(::SystemModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAfOSystemModuleFu64), grabber.handle, UInt64(address), out), "system.gcReadPortValueFloat32")
end

@inline function _gc_read_port_value_float32(::InterfaceModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAfOInterfaceModuleFu64), grabber.handle, UInt64(address), out), "interface.gcReadPortValueFloat32")
end

@inline function _gc_read_port_value_float32(::DeviceModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAfODeviceModuleFu64), grabber.handle, UInt64(address), out), "device.gcReadPortValueFloat32")
end

@inline function _gc_read_port_value_float32(::StreamModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAfOStreamModuleFu64), grabber.handle, UInt64(address), out), "stream.gcReadPortValueFloat32")
end

@inline function _gc_read_port_value_float32(::RemoteModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAfORemoteModuleFu64), grabber.handle, UInt64(address), out), "remote.gcReadPortValueFloat32")
end

@inline function _gc_read_port_string(::SystemModule, grabber, address, str)
    _check(_egcall(Val(:gcReadPortValueASsOSystemModuleFu64), grabber.handle, UInt64(address), str), "system.gcReadPortValueString")
end

@inline function _gc_read_port_string(::InterfaceModule, grabber, address, str)
    _check(_egcall(Val(:gcReadPortValueASsOInterfaceModuleFu64), grabber.handle, UInt64(address), str), "interface.gcReadPortValueString")
end

@inline function _gc_read_port_string(::DeviceModule, grabber, address, str)
    _check(_egcall(Val(:gcReadPortValueASsODeviceModuleFu64), grabber.handle, UInt64(address), str), "device.gcReadPortValueString")
end

@inline function _gc_read_port_string(::StreamModule, grabber, address, str)
    _check(_egcall(Val(:gcReadPortValueASsOStreamModuleFu64), grabber.handle, UInt64(address), str), "stream.gcReadPortValueString")
end

@inline function _gc_read_port_string(::RemoteModule, grabber, address, str)
    _check(_egcall(Val(:gcReadPortValueASsORemoteModuleFu64), grabber.handle, UInt64(address), str), "remote.gcReadPortValueString")
end

@inline function _gc_read_port_string_list(::SystemModule, grabber, address, vec)
    _check(_egcall(Val(:gcReadPortValueASv_std_stringOSystemModuleFu64), grabber.handle, UInt64(address), vec), "system.gcReadPortValueStringList")
end

@inline function _gc_read_port_string_list(::InterfaceModule, grabber, address, vec)
    _check(_egcall(Val(:gcReadPortValueASv_std_stringOInterfaceModuleFu64), grabber.handle, UInt64(address), vec), "interface.gcReadPortValueStringList")
end

@inline function _gc_read_port_string_list(::DeviceModule, grabber, address, vec)
    _check(_egcall(Val(:gcReadPortValueASv_std_stringODeviceModuleFu64), grabber.handle, UInt64(address), vec), "device.gcReadPortValueStringList")
end

@inline function _gc_read_port_string_list(::StreamModule, grabber, address, vec)
    _check(_egcall(Val(:gcReadPortValueASv_std_stringOStreamModuleFu64), grabber.handle, UInt64(address), vec), "stream.gcReadPortValueStringList")
end

@inline function _gc_read_port_string_list(::RemoteModule, grabber, address, vec)
    _check(_egcall(Val(:gcReadPortValueASv_std_stringORemoteModuleFu64), grabber.handle, UInt64(address), vec), "remote.gcReadPortValueStringList")
end

@inline function _gc_read_port_buffer(::SystemModule, grabber, address, vec)
    _check(_egcall(Val(:gcReadPortValueASvcOSystemModuleFu64), grabber.handle, UInt64(address), vec), "system.gcReadPortValueBuffer")
end

@inline function _gc_read_port_buffer(::InterfaceModule, grabber, address, vec)
    _check(_egcall(Val(:gcReadPortValueASvcOInterfaceModuleFu64), grabber.handle, UInt64(address), vec), "interface.gcReadPortValueBuffer")
end

@inline function _gc_read_port_buffer(::DeviceModule, grabber, address, vec)
    _check(_egcall(Val(:gcReadPortValueASvcODeviceModuleFu64), grabber.handle, UInt64(address), vec), "device.gcReadPortValueBuffer")
end

@inline function _gc_read_port_buffer(::StreamModule, grabber, address, vec)
    _check(_egcall(Val(:gcReadPortValueASvcOStreamModuleFu64), grabber.handle, UInt64(address), vec), "stream.gcReadPortValueBuffer")
end

@inline function _gc_read_port_buffer(::RemoteModule, grabber, address, vec)
    _check(_egcall(Val(:gcReadPortValueASvcORemoteModuleFu64), grabber.handle, UInt64(address), vec), "remote.gcReadPortValueBuffer")
end

@inline function _gc_read_port_ptr(::SystemModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAcptrOSystemModuleFu64), grabber.handle, UInt64(address), out), "system.gcReadPortValuePtr")
end

@inline function _gc_read_port_ptr(::InterfaceModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAcptrOInterfaceModuleFu64), grabber.handle, UInt64(address), out), "interface.gcReadPortValuePtr")
end

@inline function _gc_read_port_ptr(::DeviceModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAcptrODeviceModuleFu64), grabber.handle, UInt64(address), out), "device.gcReadPortValuePtr")
end

@inline function _gc_read_port_ptr(::StreamModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAcptrOStreamModuleFu64), grabber.handle, UInt64(address), out), "stream.gcReadPortValuePtr")
end

@inline function _gc_read_port_ptr(::RemoteModule, grabber, address, out)
    _check(_egcall(Val(:gcReadPortValueAcptrORemoteModuleFu64), grabber.handle, UInt64(address), out), "remote.gcReadPortValuePtr")
end

@inline function _gc_write_port_value_int8(::SystemModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWi8OSystemModuleFu64i8), grabber.handle, UInt64(address), Int8(value)), "system.gcWritePortValueInt8")
end

@inline function _gc_write_port_value_int8(::InterfaceModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWi8OInterfaceModuleFu64i8), grabber.handle, UInt64(address), Int8(value)), "interface.gcWritePortValueInt8")
end

@inline function _gc_write_port_value_int8(::DeviceModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWi8ODeviceModuleFu64i8), grabber.handle, UInt64(address), Int8(value)), "device.gcWritePortValueInt8")
end

@inline function _gc_write_port_value_int8(::StreamModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWi8OStreamModuleFu64i8), grabber.handle, UInt64(address), Int8(value)), "stream.gcWritePortValueInt8")
end

@inline function _gc_write_port_value_int8(::RemoteModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWi8ORemoteModuleFu64i8), grabber.handle, UInt64(address), Int8(value)), "remote.gcWritePortValueInt8")
end

@inline function _gc_write_port_value_int16(::SystemModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWi16OSystemModuleFu64i16), grabber.handle, UInt64(address), Int16(value)), "system.gcWritePortValueInt16")
end

@inline function _gc_write_port_value_int16(::InterfaceModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWi16OInterfaceModuleFu64i16), grabber.handle, UInt64(address), Int16(value)), "interface.gcWritePortValueInt16")
end

@inline function _gc_write_port_value_int16(::DeviceModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWi16ODeviceModuleFu64i16), grabber.handle, UInt64(address), Int16(value)), "device.gcWritePortValueInt16")
end

@inline function _gc_write_port_value_int16(::StreamModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWi16OStreamModuleFu64i16), grabber.handle, UInt64(address), Int16(value)), "stream.gcWritePortValueInt16")
end

@inline function _gc_write_port_value_int16(::RemoteModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWi16ORemoteModuleFu64i16), grabber.handle, UInt64(address), Int16(value)), "remote.gcWritePortValueInt16")
end

@inline function _gc_write_port_value_int64(::SystemModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWi64OSystemModuleFu64i64), grabber.handle, UInt64(address), Int64(value)), "system.gcWritePortValueInt64")
end

@inline function _gc_write_port_value_int64(::InterfaceModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWi64OInterfaceModuleFu64i64), grabber.handle, UInt64(address), Int64(value)), "interface.gcWritePortValueInt64")
end

@inline function _gc_write_port_value_int64(::DeviceModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWi64ODeviceModuleFu64i64), grabber.handle, UInt64(address), Int64(value)), "device.gcWritePortValueInt64")
end

@inline function _gc_write_port_value_int64(::StreamModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWi64OStreamModuleFu64i64), grabber.handle, UInt64(address), Int64(value)), "stream.gcWritePortValueInt64")
end

@inline function _gc_write_port_value_int64(::RemoteModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWi64ORemoteModuleFu64i64), grabber.handle, UInt64(address), Int64(value)), "remote.gcWritePortValueInt64")
end

@inline function _gc_write_port_value_float64(::SystemModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWdOSystemModuleFu64d), grabber.handle, UInt64(address), Cdouble(value)), "system.gcWritePortValueFloat64")
end

@inline function _gc_write_port_value_float64(::InterfaceModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWdOInterfaceModuleFu64d), grabber.handle, UInt64(address), Cdouble(value)), "interface.gcWritePortValueFloat64")
end

@inline function _gc_write_port_value_float64(::DeviceModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWdODeviceModuleFu64d), grabber.handle, UInt64(address), Cdouble(value)), "device.gcWritePortValueFloat64")
end

@inline function _gc_write_port_value_float64(::StreamModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWdOStreamModuleFu64d), grabber.handle, UInt64(address), Cdouble(value)), "stream.gcWritePortValueFloat64")
end

@inline function _gc_write_port_value_float64(::RemoteModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWdORemoteModuleFu64d), grabber.handle, UInt64(address), Cdouble(value)), "remote.gcWritePortValueFloat64")
end

@inline function _gc_write_port_value_uint8(::SystemModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWu8OSystemModuleFu64u8), grabber.handle, UInt64(address), UInt8(value)), "system.gcWritePortValueUInt8")
end

@inline function _gc_write_port_value_uint8(::InterfaceModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWu8OInterfaceModuleFu64u8), grabber.handle, UInt64(address), UInt8(value)), "interface.gcWritePortValueUInt8")
end

@inline function _gc_write_port_value_uint8(::DeviceModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWu8ODeviceModuleFu64u8), grabber.handle, UInt64(address), UInt8(value)), "device.gcWritePortValueUInt8")
end

@inline function _gc_write_port_value_uint8(::StreamModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWu8OStreamModuleFu64u8), grabber.handle, UInt64(address), UInt8(value)), "stream.gcWritePortValueUInt8")
end

@inline function _gc_write_port_value_uint8(::RemoteModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWu8ORemoteModuleFu64u8), grabber.handle, UInt64(address), UInt8(value)), "remote.gcWritePortValueUInt8")
end

@inline function _gc_write_port_value_uint16(::SystemModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWu16OSystemModuleFu64u16), grabber.handle, UInt64(address), UInt16(value)), "system.gcWritePortValueUInt16")
end

@inline function _gc_write_port_value_uint16(::InterfaceModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWu16OInterfaceModuleFu64u16), grabber.handle, UInt64(address), UInt16(value)), "interface.gcWritePortValueUInt16")
end

@inline function _gc_write_port_value_uint16(::DeviceModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWu16ODeviceModuleFu64u16), grabber.handle, UInt64(address), UInt16(value)), "device.gcWritePortValueUInt16")
end

@inline function _gc_write_port_value_uint16(::StreamModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWu16OStreamModuleFu64u16), grabber.handle, UInt64(address), UInt16(value)), "stream.gcWritePortValueUInt16")
end

@inline function _gc_write_port_value_uint16(::RemoteModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWu16ORemoteModuleFu64u16), grabber.handle, UInt64(address), UInt16(value)), "remote.gcWritePortValueUInt16")
end

@inline function _gc_write_port_value_uint32(::SystemModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWu32OSystemModuleFu64u32), grabber.handle, UInt64(address), UInt32(value)), "system.gcWritePortValueUInt32")
end

@inline function _gc_write_port_value_uint32(::InterfaceModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWu32OInterfaceModuleFu64u32), grabber.handle, UInt64(address), UInt32(value)), "interface.gcWritePortValueUInt32")
end

@inline function _gc_write_port_value_uint32(::DeviceModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWu32ODeviceModuleFu64u32), grabber.handle, UInt64(address), UInt32(value)), "device.gcWritePortValueUInt32")
end

@inline function _gc_write_port_value_uint32(::StreamModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWu32OStreamModuleFu64u32), grabber.handle, UInt64(address), UInt32(value)), "stream.gcWritePortValueUInt32")
end

@inline function _gc_write_port_value_uint32(::RemoteModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWu32ORemoteModuleFu64u32), grabber.handle, UInt64(address), UInt32(value)), "remote.gcWritePortValueUInt32")
end

@inline function _gc_write_port_value_uint64(::SystemModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWu64OSystemModuleFu64u64), grabber.handle, UInt64(address), UInt64(value)), "system.gcWritePortValueUInt64")
end

@inline function _gc_write_port_value_uint64(::InterfaceModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWu64OInterfaceModuleFu64u64), grabber.handle, UInt64(address), UInt64(value)), "interface.gcWritePortValueUInt64")
end

@inline function _gc_write_port_value_uint64(::DeviceModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWu64ODeviceModuleFu64u64), grabber.handle, UInt64(address), UInt64(value)), "device.gcWritePortValueUInt64")
end

@inline function _gc_write_port_value_uint64(::StreamModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWu64OStreamModuleFu64u64), grabber.handle, UInt64(address), UInt64(value)), "stream.gcWritePortValueUInt64")
end

@inline function _gc_write_port_value_uint64(::RemoteModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWu64ORemoteModuleFu64u64), grabber.handle, UInt64(address), UInt64(value)), "remote.gcWritePortValueUInt64")
end

@inline function _gc_write_port_value_float32(::SystemModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWfOSystemModuleFu64f), grabber.handle, UInt64(address), Cfloat(value)), "system.gcWritePortValueFloat32")
end

@inline function _gc_write_port_value_float32(::InterfaceModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWfOInterfaceModuleFu64f), grabber.handle, UInt64(address), Cfloat(value)), "interface.gcWritePortValueFloat32")
end

@inline function _gc_write_port_value_float32(::DeviceModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWfODeviceModuleFu64f), grabber.handle, UInt64(address), Cfloat(value)), "device.gcWritePortValueFloat32")
end

@inline function _gc_write_port_value_float32(::StreamModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWfOStreamModuleFu64f), grabber.handle, UInt64(address), Cfloat(value)), "stream.gcWritePortValueFloat32")
end

@inline function _gc_write_port_value_float32(::RemoteModule, grabber, address, value)
    _check(_egcall(Val(:gcWritePortValueWfORemoteModuleFu64f), grabber.handle, UInt64(address), Cfloat(value)), "remote.gcWritePortValueFloat32")
end
function _with_vector_char_from(data::AbstractVector{UInt8}, f::Function)
    return _with_vector_char() do vec
        for b in data
            _check(LibEGrabber.eustd_vector_char_push_backFc(vec, Cchar(b)), "std_vector_char_push_back")
        end
        f(vec)
    end
end

function get(mod::AbstractModule, feature::AbstractString, ::Type{String})
    return _get_string(mod, mod.grabber, feature)
end

function get(mod::AbstractModule, feature::AbstractString, ::Type{Int64})
    out = Ref{Int64}()
    _get_integer(mod, mod.grabber, feature, out)
    return out[]
end

function get(mod::AbstractModule, feature::AbstractString, ::Type{Bool})
    out = Ref{Int64}()
    _get_integer(mod, mod.grabber, feature, out)
    return out[] != 0
end

function get(mod::AbstractModule, feature::AbstractString, ::Type{Float64})
    out = Ref{Cdouble}()
    _get_float(mod, mod.grabber, feature, out)
    return Float64(out[])
end

get(mod::AbstractModule, feature::AbstractString) = get(mod, feature, String)

function get(mod::AbstractModule, feature::AbstractString, ::Type{Vector{String}})
    return _with_vector_std_string() do vec
        _get_string_list(mod, mod.grabber, feature, vec)
        _vector_std_string_to_julia(vec)
    end
end

function get(mod::AbstractModule, feature::AbstractString, ::Type{Vector{UInt8}})
    size = get(mod, feature * ".Length", Int64)
    data = Vector{UInt8}(undef, Int(size))
    _get_register(mod, mod.grabber, feature, data)
    return data
end

function set(mod::AbstractModule, feature::AbstractString, value::AbstractString)
    _set_string(mod, mod.grabber, feature, value)
    return nothing
end

function set(mod::AbstractModule, feature::AbstractString, value::Integer)
    _set_integer(mod, mod.grabber, feature, value)
    return nothing
end

function set(mod::AbstractModule, feature::AbstractString, value::AbstractFloat)
    _set_float(mod, mod.grabber, feature, value)
    return nothing
end

function set(mod::AbstractModule, feature::AbstractString, value::AbstractVector{UInt8})
    _set_register(mod, mod.grabber, feature, value)
    return nothing
end

set!(mod::AbstractModule, feature::AbstractString, value) = set(mod, feature, value)

function execute(mod::AbstractModule, feature::AbstractString)
    _execute_feature(mod, mod.grabber, feature)
    return nothing
end

execute!(mod::AbstractModule, feature::AbstractString) = execute(mod, feature)

function attach_event(mod::AbstractModule, event_id::Integer, event_data::Union{Nothing,AbstractVector{UInt8}}=nothing)
    buffer = event_data === nothing ? C_NULL : pointer(event_data)
    size = event_data === nothing ? 0 : length(event_data)
    _attach_event(mod, mod.grabber, event_id, buffer, size)
    return nothing
end

attach_event!(mod::AbstractModule, event_id::Integer, event_data::Union{Nothing,AbstractVector{UInt8}}=nothing) =
    attach_event(mod, event_id, event_data)

function invalidate(mod::AbstractModule, feature::AbstractString)
    _invalidate_feature(mod, mod.grabber, feature)
    return nothing
end

invalidate!(mod::AbstractModule, feature::AbstractString) = invalidate(mod, feature)

attributes(mod::AbstractModule) = get(mod, query.attributes(), String)

features(mod::AbstractModule, available_only::Bool=true) =
    get(mod, query.features(available_only), Vector{String})

features_of(mod::AbstractModule, category::AbstractString, available_only::Bool=true) =
    get(mod, query.features_of(category, available_only), Vector{String})

categories(mod::AbstractModule, available_only::Bool=true) =
    get(mod, query.categories(available_only), Vector{String})

categories_of(mod::AbstractModule, category::AbstractString, available_only::Bool=true) =
    get(mod, query.categories_of(category, available_only), Vector{String})

enum_entries(mod::AbstractModule, feature::AbstractString, available_only::Bool=true) =
    get(mod, query.enum_entries(feature, available_only), Vector{String})

available(mod::AbstractModule, feature::AbstractString) =
    get(mod, query.available(feature), Bool)

readable(mod::AbstractModule, feature::AbstractString) =
    get(mod, query.readable(feature), Bool)

writeable(mod::AbstractModule, feature::AbstractString) =
    get(mod, query.writeable(feature), Bool)

implemented(mod::AbstractModule, feature::AbstractString) =
    get(mod, query.implemented(feature), Bool)

command(mod::AbstractModule, feature::AbstractString) =
    get(mod, query.command(feature), Bool)

done(mod::AbstractModule, feature::AbstractString) =
    get(mod, query.done(feature), Bool)

interfaces(mod::AbstractModule, feature::AbstractString) =
    get(mod, query.interfaces(feature), Vector{String})

source(mod::AbstractModule, feature::AbstractString) =
    get(mod, query.source(feature), String)

xml(mod::AbstractModule) = get(mod, query.xml(), String)

info(mod::AbstractModule, feature::AbstractString, what::AbstractString) =
    get(mod, query.info(feature, what), String)

declared(mod::AbstractModule) =
    get(mod, query.declared(), Vector{String})

declare_integer(mod::AbstractModule, name::AbstractString) =
    set(mod, action.declare_integer(), name)

declare_float(mod::AbstractModule, name::AbstractString) =
    set(mod, action.declare_float(), name)

declare_string(mod::AbstractModule, name::AbstractString) =
    set(mod, action.declare_string(), name)

undeclare(mod::AbstractModule, name::AbstractString) =
    set(mod, action.undeclare(), name)

get_info(::RemoteModule, cmd::Integer, info_datatype::Union{Nothing,Integer}=nothing) =
    throw(ArgumentError("get_info is not supported for RemoteModule"))

function get_info(mod::AbstractModule, cmd::Integer, info_datatype::Union{Nothing,Integer}=nothing)
    if info_datatype === nothing
        box = Ref{LibEGrabber.Eur_InfoCommandInfo}()
        _get_info_command_datatype(mod, mod.grabber, cmd, box)
        info_datatype = _info_command_datatype(box[])
        LibEGrabber.euEurCINFO_destroy(box[])
    end
    if info_datatype == LibEGrabber.INFO_DATATYPE_STRING
        return _with_std_string() do str
            _get_info_string(mod, mod.grabber, cmd, str)
            _std_string_to_julia(str)
        end
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_STRINGLIST
        return _with_vector_std_string() do vec
            _get_info_string_list(mod, mod.grabber, cmd, vec)
            _vector_std_string_to_julia(vec)
        end
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_BUFFER
        return _with_vector_char() do vec
            _get_info_buffer(mod, mod.grabber, cmd, vec)
            _vector_char_to_julia(vec)
        end
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_BOOL8
        out = Ref{LibEGrabber.bool8_t}()
        _get_info_bool(mod, mod.grabber, cmd, out)
        return out[] != 0
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_SIZET
        out = Ref{Csize_t}()
        _get_info_sizet(mod, mod.grabber, cmd, out)
        return Int(out[])
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_INT16
        out = Ref{Int16}()
        _get_info_int16(mod, mod.grabber, cmd, out)
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_INT32
        out = Ref{Int32}()
        _get_info_int32(mod, mod.grabber, cmd, out)
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_INT64
        out = Ref{Int64}()
        _get_info_int64(mod, mod.grabber, cmd, out)
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_UINT16
        out = Ref{UInt16}()
        _get_info_uint16(mod, mod.grabber, cmd, out)
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_UINT32
        out = Ref{UInt32}()
        _get_info_uint32(mod, mod.grabber, cmd, out)
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_UINT64
        out = Ref{UInt64}()
        _get_info_uint64(mod, mod.grabber, cmd, out)
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_FLOAT64
        out = Ref{Cdouble}()
        _get_info_float64(mod, mod.grabber, cmd, out)
        return Float64(out[])
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_PTR
        out = Ref{Ptr{Cvoid}}()
        _get_info_ptr(mod, mod.grabber, cmd, out)
        return out[]
    end
    throw(ArgumentError("unsupported info datatype $(info_datatype)"))
end

function gc_read_port(mod::AbstractModule, address::Integer, size::Integer)
    return _with_vector_char() do vec
        _gc_read_port(mod, mod.grabber, address, size, vec)
        _vector_char_to_julia(vec)
    end
end

function gc_write_port(mod::AbstractModule, address::Integer, data::AbstractVector{UInt8})
    _with_vector_char_from(data) do vec
        _gc_write_port(mod, mod.grabber, address, vec)
    end
    return nothing
end

function gc_read_port_value(mod::AbstractModule, address::Integer, ::Type{Bool})
    out = Ref{LibEGrabber.bool8_t}()
    _gc_read_port_value_bool(mod, mod.grabber, address, out)
    return out[] != 0
end

function gc_read_port_value(mod::AbstractModule, address::Integer, ::Type{Int64})
    out = Ref{Int64}()
    _gc_read_port_value_int64(mod, mod.grabber, address, out)
    return out[]
end

function gc_read_port_value(mod::AbstractModule, address::Integer, ::Type{Int32})
    out = Ref{Int32}()
    _gc_read_port_value_int32(mod, mod.grabber, address, out)
    return out[]
end

function gc_read_port_value(mod::AbstractModule, address::Integer, ::Type{Int16})
    out = Ref{Int16}()
    _gc_read_port_value_int16(mod, mod.grabber, address, out)
    return out[]
end

function gc_read_port_value(mod::AbstractModule, address::Integer, ::Type{Int8})
    out = Ref{Int8}()
    _gc_read_port_value_int8(mod, mod.grabber, address, out)
    return out[]
end

function gc_read_port_value(mod::AbstractModule, address::Integer, ::Type{UInt64})
    out = Ref{UInt64}()
    _gc_read_port_value_uint64(mod, mod.grabber, address, out)
    return out[]
end

function gc_read_port_value(mod::AbstractModule, address::Integer, ::Type{UInt32})
    out = Ref{UInt32}()
    _gc_read_port_value_uint32(mod, mod.grabber, address, out)
    return out[]
end

function gc_read_port_value(mod::AbstractModule, address::Integer, ::Type{UInt16})
    out = Ref{UInt16}()
    _gc_read_port_value_uint16(mod, mod.grabber, address, out)
    return out[]
end

function gc_read_port_value(mod::AbstractModule, address::Integer, ::Type{UInt8})
    out = Ref{UInt8}()
    _gc_read_port_value_uint8(mod, mod.grabber, address, out)
    return out[]
end

function gc_read_port_value(mod::AbstractModule, address::Integer, ::Type{Float64})
    out = Ref{Cdouble}()
    _gc_read_port_value_float64(mod, mod.grabber, address, out)
    return Float64(out[])
end

function gc_read_port_value(mod::AbstractModule, address::Integer, ::Type{Float32})
    out = Ref{Cfloat}()
    _gc_read_port_value_float32(mod, mod.grabber, address, out)
    return Float32(out[])
end
function gc_read_port_value(mod::AbstractModule, address::Integer, ::Type{String})
    return _with_std_string() do str
        _gc_read_port_string(mod, mod.grabber, address, str)
        _std_string_to_julia(str)
    end
end

function gc_read_port_value(mod::AbstractModule, address::Integer, ::Type{Vector{String}})
    return _with_vector_std_string() do vec
        _gc_read_port_string_list(mod, mod.grabber, address, vec)
        _vector_std_string_to_julia(vec)
    end
end

function gc_read_port_value(mod::AbstractModule, address::Integer, ::Type{Vector{UInt8}})
    return _with_vector_char() do vec
        _gc_read_port_buffer(mod, mod.grabber, address, vec)
        _vector_char_to_julia(vec)
    end
end

function gc_read_port_value(mod::AbstractModule, address::Integer, ::Type{Ptr{Cvoid}})
    out = Ref{Cstring}()
    _gc_read_port_ptr(mod, mod.grabber, address, out)
    return convert(Ptr{Cvoid}, out[])
end

gc_write_port_value(mod::AbstractModule, address::Integer, value::Int8) =
    _gc_write_port_value_int8(mod, mod.grabber, address, value)

gc_write_port_value(mod::AbstractModule, address::Integer, value::Int16) =
    _gc_write_port_value_int16(mod, mod.grabber, address, value)

gc_write_port_value(mod::AbstractModule, address::Integer, value::Integer) =
    _gc_write_port_value_int64(mod, mod.grabber, address, value)

gc_write_port_value(mod::AbstractModule, address::Integer, value::Float32) =
    _gc_write_port_value_float32(mod, mod.grabber, address, value)

gc_write_port_value(mod::AbstractModule, address::Integer, value::AbstractFloat) =
    _gc_write_port_value_float64(mod, mod.grabber, address, value)

gc_write_port_value(mod::AbstractModule, address::Integer, value::UInt8) =
    _gc_write_port_value_uint8(mod, mod.grabber, address, value)

gc_write_port_value(mod::AbstractModule, address::Integer, value::UInt16) =
    _gc_write_port_value_uint16(mod, mod.grabber, address, value)

gc_write_port_value(mod::AbstractModule, address::Integer, value::UInt32) =
    _gc_write_port_value_uint32(mod, mod.grabber, address, value)

gc_write_port_value(mod::AbstractModule, address::Integer, value::Unsigned) =
    _gc_write_port_value_uint64(mod, mod.grabber, address, value)

function gc_read_port_string(mod::AbstractModule, address::Integer, size::Integer)
    data = gc_read_port(mod, address, size)
    nul = findfirst(==(0x00), data)
    if nul === nothing
        return String(copy(data))
    end
    return String(copy(data[1:(nul - 1)]))
end

mutable struct EGrabberGenICam{G<:AbstractGrabber}
    grabber::G
    system::Union{SystemModule{G},Nothing}
    interface::Union{InterfaceModule{G},Nothing}
    device::Union{DeviceModule{G},Nothing}
    remote::Union{RemoteModule{G},Nothing}
    stream::Union{StreamModule{G},Nothing}
end

function EGrabberGenICam(grabber::AbstractGrabber, ix::Integer=1)
    ix >= 1 || throw(ArgumentError("ix must use Julia's 1-based indexing."))
    grabber = grabber::EGrabber
    c_index = ix - 1
    sys = Ref{LibEGrabber.PORT_HANDLE}()
    ifh = Ref{LibEGrabber.PORT_HANDLE}()
    dev = Ref{LibEGrabber.PORT_HANDLE}()
    rem = Ref{LibEGrabber.PORT_HANDLE}()
    ds = Ref{LibEGrabber.PORT_HANDLE}()
    _check(_egcall(Val(:getSystemPortFi), grabber.handle, Cint(c_index), sys), "systemPort")
    _check(_egcall(Val(:getInterfacePortFi), grabber.handle, Cint(c_index), ifh), "interfacePort")
    _check(_egcall(Val(:getDevicePortFi), grabber.handle, Cint(c_index), dev), "devicePort")
    _check(_egcall(Val(:getRemotePortFi), grabber.handle, Cint(c_index), rem), "remotePort")
    _check(_egcall(Val(:getStreamPortFi), grabber.handle, Cint(c_index), ds), "streamPort")
    return EGrabberGenICam{typeof(grabber)}(
        grabber,
        sys[] == C_NULL ? nothing : SystemModule{typeof(grabber)}(grabber),
        ifh[] == C_NULL ? nothing : InterfaceModule{typeof(grabber)}(grabber),
        dev[] == C_NULL ? nothing : DeviceModule{typeof(grabber)}(grabber),
        rem[] == C_NULL ? nothing : RemoteModule{typeof(grabber)}(grabber),
        ds[] == C_NULL ? nothing : StreamModule{typeof(grabber)}(grabber),
    )
end

mutable struct EGrabber{Model<:AbstractCallbackModel,Handle} <: AbstractGrabber
    handle::Handle
    gentl::EGenTL
    system::Union{SystemModule{EGrabber{Model,Handle}},Nothing}
    interface::Union{InterfaceModule{EGrabber{Model,Handle}},Nothing}
    device::Union{DeviceModule{EGrabber{Model,Handle}},Nothing}
    remote::Union{RemoteModule{EGrabber{Model,Handle}},Nothing}
    stream::Union{StreamModule{EGrabber{Model,Handle}},Nothing}
    grabber_count::Int
    buffers::IdDict{Any,Any}
    buffer_lock::ReentrantLock
    callback_failures::Dict{Any,Any}
    callback_lock::ReentrantLock
    contexts::Dict{Any,Any}
end

const Grabber = EGrabber

callback_model(::EGrabber{Model}) where {Model} = Model

function _finalize!(grabber::EGrabber)
    grabber.handle == C_NULL && return _ok_rc
    handle = grabber.handle
    grabber.handle = _null_pointer(typeof(handle))
    rc = _egcall(Val(:shutdown), handle)
    empty!(grabber.buffers)
    empty!(grabber.contexts)
    return rc
end

function Base.close(grabber::EGrabber)
    _check(_finalize!(grabber), "EGrabber.shutdown")
    return nothing
end

function _setup_modules(grabber::EGrabber)
    GrabberType = typeof(grabber)
    sys = Ref{LibEGrabber.PORT_HANDLE}()
    ifh = Ref{LibEGrabber.PORT_HANDLE}()
    dev = Ref{LibEGrabber.PORT_HANDLE}()
    rem = Ref{LibEGrabber.PORT_HANDLE}()
    ds = Ref{LibEGrabber.PORT_HANDLE}()
    _check(_egcall(Val(:getSystemPortFi), grabber.handle, Cint(0), sys), "systemPort")
    _check(_egcall(Val(:getInterfacePortFi), grabber.handle, Cint(0), ifh), "interfacePort")
    _check(_egcall(Val(:getDevicePortFi), grabber.handle, Cint(0), dev), "devicePort")
    _check(_egcall(Val(:getRemotePortFi), grabber.handle, Cint(0), rem), "remotePort")
    _check(_egcall(Val(:getStreamPortFi), grabber.handle, Cint(0), ds), "streamPort")
    grabber.system = sys[] == C_NULL ? nothing : SystemModule{GrabberType}(grabber)
    grabber.interface = ifh[] == C_NULL ? nothing : InterfaceModule{GrabberType}(grabber)
    grabber.device = dev[] == C_NULL ? nothing : DeviceModule{GrabberType}(grabber)
    grabber.remote = rem[] == C_NULL ? nothing : RemoteModule{GrabberType}(grabber)
    grabber.stream = ds[] == C_NULL ? nothing : StreamModule{GrabberType}(grabber)
    return grabber
end

struct EGrabberGenICamList
    grabber::EGrabber
end

Base.length(list::EGrabberGenICamList) = list.grabber.grabber_count
Base.firstindex(::EGrabberGenICamList) = 1
Base.lastindex(list::EGrabberGenICamList) = length(list)

function Base.iterate(list::EGrabberGenICamList, index::Int=1)
    index > length(list) && return nothing
    return (list[index], index + 1)
end

function Base.getindex(list::EGrabberGenICamList, ix::Integer)
    1 <= ix <= length(list) || throw(BoundsError(list, ix))
    return EGrabberGenICam(list.grabber, ix)
end

function Base.getproperty(grabber::EGrabber, name::Symbol)
    if name === :grabbers
        return EGrabberGenICamList(grabber)
    end
    return getfield(grabber, name)
end

Base.propertynames(::EGrabber, private::Bool=false) = private ?
    (fieldnames(EGrabber)..., :grabbers) : (:system, :interface, :device, :remote, :stream, :grabbers)

function Base.setproperty!(grabber::EGrabber, name::Symbol, value)
    sname = String(name)
    if startswith(sname, "on_") && endswith(sname, "_event")
        inner = sname[4:(end - 6)]
        parts = split(inner, "_")
        camel = join(map(capitalizefirst, parts))
        event_sym = Symbol(camel * "Data")
        register_callback(grabber, event_sym, value)
        return value
    end
    setfield!(grabber, name, value)
end

function _create_grabber(::Type{Model}, data::EGenTL, interface::Union{Integer,Nothing}, device::Union{Integer,Nothing}, data_stream::Union{Integer,Nothing}, device_open_flags, remote_required::Bool) where {Model<:AbstractCallbackModel}
    out = Ref{_callback_handle_type(Model)}()
    ii = interface === nothing ? -1 : Int(interface) - 1
    di = device === nothing ? -1 : Int(device) - 1
    si = data_stream === nothing ? -1 : Int(data_stream) - 1
    ii >= -1 || throw(ArgumentError("interface must use Julia's 1-based indexing or be nothing."))
    di >= -1 || throw(ArgumentError("device must use Julia's 1-based indexing or be nothing."))
    si >= -1 || throw(ArgumentError("data_stream must use Julia's 1-based indexing or be nothing."))
    _check(
        _egcreate(Model, Val(:createFEur_EGenTLiiiDAFb8),
            data.handle,
            Cint(ii),
            Cint(di),
            Cint(si),
            Cint(Int(device_open_flags)),
            _to_bool8(remote_required),
            out,
        ),
        "EGrabber(EGenTL)",
    )
    return (out = out, gentl = data, grabber_count = 1)
end

function _create_grabber(::Type{Model}, data::EGrabberInfo, interface, device, data_stream, device_open_flags, remote_required::Bool) where {Model<:AbstractCallbackModel}
    out = Ref{_callback_handle_type(Model)}()
    _check(
        _egcreate(Model, Val(:createFEurEGInfoDAFb8),
            data.handle,
            Cint(Int(device_open_flags)),
            _to_bool8(remote_required),
            out,
        ),
        "EGrabber(EGrabberInfo)",
    )
    return (out = out, gentl = data.gentl, grabber_count = 1)
end

function _create_grabber(::Type{Model}, data::EGrabberCameraInfo, interface, device, data_stream, device_open_flags, remote_required::Bool) where {Model<:AbstractCallbackModel}
    out = Ref{_callback_handle_type(Model)}()
    _check(
        _egcreate(Model, Val(:createFEurEGCameraInfoDAF),
            data.handle,
            Cint(Int(device_open_flags)),
            out,
        ),
        "EGrabber(EGrabberCameraInfo)",
    )
    return (out = out, gentl = data.gentl, grabber_count = length(data.grabbers))
end

function EGrabber(
    data;
    callback_model::Type{<:AbstractCallbackModel}=CallbackOnDemand,
    interface::Union{Integer,Nothing}=1,
    device::Union{Integer,Nothing}=1,
    data_stream::Union{Integer,Nothing}=1,
    device_open_flags=LibEGrabber.DEVICE_ACCESS_CONTROL,
    remote_required::Bool=true,
)
    init = _create_grabber(callback_model, data, interface, device, data_stream, device_open_flags, remote_required)
    handle = init.out[]
    grabber = EGrabber{callback_model,typeof(handle)}(handle, init.gentl, nothing, nothing, nothing, nothing, nothing, init.grabber_count, IdDict{Any,Any}(), ReentrantLock(), Dict{Any,Any}(), ReentrantLock(), Dict{Any,Any}())
    finalizer(_finalize!, grabber)
    return _setup_modules(grabber)
end

function EGrabber(f::Function, data; kwargs...)
    grabber = EGrabber(data; kwargs...)
    try
        return f(grabber)
    finally
        close(grabber)
    end
end

mutable struct BufferIndexRange
    handle::LibEGrabber.Eur_BufferIndexRange
end

function _finalize!(range::BufferIndexRange)
    range.handle == C_NULL && return _ok_rc
    handle = range.handle
    range.handle = _null_pointer(typeof(handle))
    return LibEGrabber.euBufferIndexRange_destroy(handle)
end

function Base.close(range::BufferIndexRange)
    _check(_finalize!(range), "BufferIndexRange.destroy")
    return nothing
end

function BufferIndexRange()
    out = Ref{LibEGrabber.Eur_BufferIndexRange}()
    _check(LibEGrabber.euBufferIndexRange_create(out), "BufferIndexRange")
    obj = BufferIndexRange(out[])
    finalizer(_finalize!, obj)
    return obj
end

function _adopt_buffer_index_range(out::Base.RefValue{LibEGrabber.Eur_BufferIndexRange})
    out[] == C_NULL && error("eGrabber returned a null buffer-index range")
    range = BufferIndexRange(out[])
    finalizer(_finalize!, range)
    return range
end

function buffer_index_at(range::BufferIndexRange, offset::Integer)
    out = Ref{Csize_t}()
    _check(LibEGrabber.euBufferIndexRange_indexAtFs(range.handle, Csize_t(offset), out), "BufferIndexRange.indexAt")
    return Int(out[])
end

function buffer_index_range_size(range::BufferIndexRange)
    out = Ref{Csize_t}()
    _check(LibEGrabber.euBufferIndexRange_size(range.handle, out), "BufferIndexRange.size")
    return Int(out[])
end

Base.length(range::BufferIndexRange) = buffer_index_range_size(range)

index_at(range::BufferIndexRange, offset::Integer) = buffer_index_at(range, offset)

function _buffer_index_range_data(range::BufferIndexRange)
    _begin = Ref{Csize_t}()
    _end = Ref{Csize_t}()
    rev = Ref{LibEGrabber.bool8_t}()
    _check(LibEGrabber.eufrom_box_Eur_BufferIndexRangeFspspb8_p(range.handle, _begin, _end, rev), "BufferIndexRange.data")
    return (range_begin = Int(_begin[]), range_end = Int(_end[]), reverse = rev[] != 0)
end

function Base.iterate(range::BufferIndexRange, state=nothing)
    data = _buffer_index_range_data(range)
    if state === nothing
        index = data.reverse ? (data.range_end - 1) : data.range_begin
    else
        index = state + (data.reverse ? -1 : 1)
    end
    if data.reverse
        index < data.range_begin && return nothing
    else
        index >= data.range_end && return nothing
    end
    return (index, index)
end

function Base.getproperty(range::BufferIndexRange, name::Symbol)
    if name === :begin
        return _buffer_index_range_data(range).range_begin
    elseif name === :end
        return _buffer_index_range_data(range).range_end
    elseif name === :reverse
        return _buffer_index_range_data(range).reverse
    end
    return getfield(range, name)
end

mutable struct GenTLMemory <: AbstractEGrabberMemory
    handle::LibEGrabber.Eur_GenTLMemory
    buffer_size::Int
    user_pointer::Ptr{Cvoid}
end

function _finalize!(memory::GenTLMemory)
    memory.handle == C_NULL && return _ok_rc
    handle = memory.handle
    memory.handle = _null_pointer(typeof(handle))
    return LibEGrabber.euGenTLMemory_destroy(handle)
end

Base.close(memory::GenTLMemory) = (_check(_finalize!(memory), "GenTLMemory.destroy"); nothing)

function GenTLMemory(; buffer_size::Integer=0, user_pointer::Ptr{Cvoid}=C_NULL)
    out = Ref{LibEGrabber.Eur_GenTLMemory}()
    if buffer_size == 0 && user_pointer == C_NULL
        _check(LibEGrabber.euGenTLMemory_create(out), "GenTLMemory.create")
    else
        _check(LibEGrabber.euGenTLMemory_createFsvp(Csize_t(buffer_size), user_pointer, out), "GenTLMemory.create")
    end
    obj = GenTLMemory(out[], Int(buffer_size), user_pointer)
    finalizer(_finalize!, obj)
    return obj
end

mutable struct _UserDataBox{T}
    value::T
end

mutable struct UserMemory{B,O,U} <: AbstractEGrabberMemory
    handle::LibEGrabber.Eur_UserMemory
    buffer::B
    owner::O
    size::Int
    user_pointer::Ptr{Cvoid}
    user_data::U
end

function _finalize!(memory::UserMemory)
    memory.handle == C_NULL && return _ok_rc
    handle = memory.handle
    memory.handle = _null_pointer(typeof(handle))
    return LibEGrabber.euUserMemory_destroy(handle)
end

Base.close(memory::UserMemory) = (_check(_finalize!(memory), "UserMemory.destroy"); nothing)

"""
    UserMemory(buffer; user_data=nothing, user_pointer=C_NULL, owner=buffer)

Announce contiguous host memory to eGrabber. `buffer` is a non-owning memory
view from the SDK's perspective. `owner` is retained until this object is
closed, and must keep the backing allocation valid for that entire lifetime.
This permits an `UnsafeArray` view over memory owned by another native buffer
pool without transferring ownership to Julia.

Set `user_data` to any Julia value, including a mutable application object, to
associate it with completed-buffer events. The object is rooted for the
lifetime of the `UserMemory` and can be recovered with `get_user_data`. No
pointer or `Ref` conversion is required in user code. `user_pointer` remains
available for low-level interoperation; it cannot be combined with
`user_data`.
"""
function UserMemory(
    buffer::DenseVector{UInt8};
    user_data=nothing,
    user_pointer::Ptr{Cvoid}=C_NULL,
    owner=buffer,
)
    size = length(buffer) * Base.elsize(buffer)
    size > 0 || throw(ArgumentError("buffer must not be empty."))
    if user_data !== nothing && user_pointer != C_NULL
        throw(ArgumentError("user_data and user_pointer cannot both be set."))
    end
    data_pointer, data_owner = _prepare_user_data(user_data)
    effective_pointer = user_data === nothing ? user_pointer : data_pointer
    out = Ref{LibEGrabber.Eur_UserMemory}()
    ptr = pointer(buffer)
    GC.@preserve buffer owner data_owner begin
        if effective_pointer == C_NULL
            _check(LibEGrabber.euUserMemory_createFvps(ptr, Csize_t(size), out), "UserMemory.create")
        else
            _check(LibEGrabber.euUserMemory_createFvpsvp(ptr, Csize_t(size), effective_pointer, out), "UserMemory.create")
        end
    end
    obj = UserMemory(out[], buffer, owner, size, effective_pointer, data_owner)
    finalizer(_finalize!, obj)
    return obj
end

function _prepare_user_data(::Nothing)
    return C_NULL, nothing
end

function _prepare_user_data(value::T) where {T}
    box = _UserDataBox{T}(value)
    return pointer_from_objref(box), box
end

function _load_user_data(pointer::Ptr{Cvoid}, ::Type{T}) where {T}
    pointer == C_NULL && throw(ArgumentError("no user data is associated with this buffer."))
    isconcretetype(T) || throw(ArgumentError("user data must be requested using its concrete type."))
    box = unsafe_pointer_to_objref(pointer)
    box isa _UserDataBox{T} || throw(ArgumentError(
        "the buffer's user data does not have type $T",
    ))
    return box.value
end

"""Return application data associated with `memory`."""
function get_user_data(memory::UserMemory{B,O,_UserDataBox{T}}) where {B,O,T}
    return memory.user_data.value
end

function get_user_data(memory::UserMemory{B,O,Nothing}) where {B,O}
    throw(ArgumentError("no user data is associated with this buffer."))
end

"""Return application data associated with `memory`, checking its concrete type."""
function get_user_data(memory::UserMemory, ::Type{T}) where {T}
    value = get_user_data(memory)
    value isa T || throw(ArgumentError("the buffer's user data does not have type $T"))
    return value::T
end

mutable struct BusMemory <: AbstractEGrabberMemory
    handle::LibEGrabber.Eur_BusMemory
    bus_address::UInt64
    size::Int
    user_pointer::Ptr{Cvoid}
end

function _finalize!(memory::BusMemory)
    memory.handle == C_NULL && return _ok_rc
    handle = memory.handle
    memory.handle = _null_pointer(typeof(handle))
    return LibEGrabber.euBusMemory_destroy(handle)
end

Base.close(memory::BusMemory) = (_check(_finalize!(memory), "BusMemory.destroy"); nothing)

function BusMemory(bus_address::Integer, size::Integer; user_pointer::Ptr{Cvoid}=C_NULL)
    out = Ref{LibEGrabber.Eur_BusMemory}()
    _check(LibEGrabber.euBusMemory_createFu64svp(UInt64(bus_address), Csize_t(size), user_pointer, out), "BusMemory.create")
    obj = BusMemory(out[], UInt64(bus_address), Int(size), user_pointer)
    finalizer(_finalize!, obj)
    return obj
end

mutable struct NvidiaRdmaMemory <: AbstractEGrabberMemory
    handle::LibEGrabber.Eur_NvidiaRdmaMemory
    device_address::Ptr{Cvoid}
    size::Int
    user_pointer::Ptr{Cvoid}
    owner::Any
end

function _finalize!(memory::NvidiaRdmaMemory)
    memory.handle == C_NULL && return _ok_rc
    handle = memory.handle
    memory.handle = _null_pointer(typeof(handle))
    return LibEGrabber.euNvidiaRdmaMemory_destroy(handle)
end

Base.close(memory::NvidiaRdmaMemory) = (_check(_finalize!(memory), "NvidiaRdmaMemory.destroy"); nothing)

function NvidiaRdmaMemory(
    device_address::Ptr{Cvoid},
    size::Integer;
    user_pointer::Ptr{Cvoid}=C_NULL,
    owner=nothing,
)
    size > 0 || throw(ArgumentError("size must be > 0."))
    size <= typemax(Int) || throw(ArgumentError("size does not fit in Int."))
    device_address != C_NULL || throw(ArgumentError("device_address must not be C_NULL."))
    out = Ref{LibEGrabber.Eur_NvidiaRdmaMemory}()
    GC.@preserve owner begin
        _check(LibEGrabber.euNvidiaRdmaMemory_createFvpsvp(device_address, Csize_t(size), user_pointer, out), "NvidiaRdmaMemory.create")
    end
    obj = NvidiaRdmaMemory(out[], device_address, Int(size), user_pointer, owner)
    finalizer(_finalize!, obj)
    return obj
end

"""
    DmaBufMemory(file_descriptor, size, offset=0; user_pointer=C_NULL, owner=nothing)

Wrap Linux DMA-BUF memory for announcement to an eGrabber data stream. The
caller owns `file_descriptor` and must keep it open until the announced buffers
are revoked. `owner` can retain the object that exported the descriptor for the
same lifetime.
"""
mutable struct DmaBufMemory <: AbstractEGrabberMemory
    handle::LibEGrabber.Eur_DmaBufMemory
    file_descriptor::Int
    size::Int
    offset::UInt32
    user_pointer::Ptr{Cvoid}
    owner::Any
end

function _finalize!(memory::DmaBufMemory)
    memory.handle == C_NULL && return _ok_rc
    handle = memory.handle
    memory.handle = _null_pointer(typeof(handle))
    return LibEGrabber.euDmaBufMemory_destroy(handle)
end

Base.close(memory::DmaBufMemory) = (_check(_finalize!(memory), "DmaBufMemory.destroy"); nothing)

function DmaBufMemory(
    file_descriptor::Integer,
    size::Integer,
    offset::Integer=0;
    user_pointer::Ptr{Cvoid}=C_NULL,
    owner=nothing,
)
    Sys.islinux() || throw(ArgumentError("DMA-BUF memory is supported only on Linux."))
    0 <= file_descriptor <= typemax(Cint) || throw(ArgumentError("file_descriptor must fit in a nonnegative Cint."))
    0 < size <= typemax(Int) || throw(ArgumentError("size must be positive and fit in Int."))
    0 <= offset <= typemax(Cuint) || throw(ArgumentError("offset must fit in a nonnegative Cuint."))

    fd = Cint(file_descriptor)
    buffer_size = Csize_t(size)
    page_offset = Cuint(offset)
    out = Ref{LibEGrabber.Eur_DmaBufMemory}()
    GC.@preserve owner begin
        _check(
            LibEGrabber.euDmaBufMemory_createFisuivp(fd, buffer_size, page_offset, user_pointer, out),
            "DmaBufMemory.create",
        )
    end
    obj = DmaBufMemory(out[], Int(file_descriptor), Int(size), UInt32(offset), user_pointer, owner)
    finalizer(_finalize!, obj)
    return obj
end

mutable struct UserMemoryArray{M<:UserMemory} <: AbstractEGrabberMemory
    handle::LibEGrabber.Eur_UserMemoryArray
    memory::M
    buffer_size::Int
end

function _finalize!(memory::UserMemoryArray)
    memory.handle == C_NULL && return _ok_rc
    handle = memory.handle
    memory.handle = _null_pointer(typeof(handle))
    return LibEGrabber.euUserMemoryArray_destroy(handle)
end

Base.close(memory::UserMemoryArray) = (_check(_finalize!(memory), "UserMemoryArray.destroy"); nothing)

memory_kind(::GenTLMemory) = GenTLMemory
memory_kind(::UserMemory) = UserMemory
memory_kind(::UserMemoryArray) = UserMemoryArray
memory_kind(::BusMemory) = BusMemory
memory_kind(::NvidiaRdmaMemory) = NvidiaRdmaMemory
memory_kind(::DmaBufMemory) = DmaBufMemory
memory_kind(memory::AbstractEGrabberMemory) = typeof(memory)

function UserMemoryArray(memory::UserMemory, buffer_size::Integer)
    out = Ref{LibEGrabber.Eur_UserMemoryArray}()
    _check(LibEGrabber.euUserMemoryArray_createFEur_UserMemorys(memory.handle, Csize_t(buffer_size), out), "UserMemoryArray.create")
    obj = UserMemoryArray(out[], memory, Int(buffer_size))
    finalizer(_finalize!, obj)
    return obj
end

function announce_and_queue(grabber::EGrabber, memory::GenTLMemory; buffer_count::Integer=1)
    out = Ref{LibEGrabber.Eur_BufferIndexRange}()
    if buffer_count == 1
        _check(_egcall(Val(:announceAndQueueFEur_GenTLMemory), grabber.handle, memory.handle, out), "announceAndQueue")
    else
        _check(_egcall(Val(:announceAndQueueFEur_GenTLMemorys), grabber.handle, memory.handle, Csize_t(buffer_count), out), "announceAndQueue")
    end
    return _adopt_buffer_index_range(out)
end

function announce_and_queue(grabber::EGrabber, memory::UserMemory)
    out = Ref{LibEGrabber.Eur_BufferIndexRange}()
    lock(grabber.buffer_lock)
    try
        _check(_egcall(Val(:announceAndQueueFEur_UserMemory), grabber.handle, memory.handle, out), "announceAndQueue")
        bir = _adopt_buffer_index_range(out)
        grabber.buffers[bir] = memory
        return bir
    finally
        unlock(grabber.buffer_lock)
    end
end

function announce_and_queue(grabber::EGrabber, memory::UserMemoryArray; reverse::Bool=false)
    out = Ref{LibEGrabber.Eur_BufferIndexRange}()
    lock(grabber.buffer_lock)
    try
        _check(_egcall(Val(:announceAndQueueFEur_UserMemoryArrayb8), grabber.handle, memory.handle, _to_bool8(reverse), out), "announceAndQueue")
        bir = _adopt_buffer_index_range(out)
        grabber.buffers[bir] = memory.memory
        return bir
    finally
        unlock(grabber.buffer_lock)
    end
end

function announce_and_queue(grabber::EGrabber, memory::BusMemory)
    out = Ref{LibEGrabber.Eur_BufferIndexRange}()
    _check(_egcall(Val(:announceAndQueueFEur_BusMemory), grabber.handle, memory.handle, out), "announceAndQueue")
    return _adopt_buffer_index_range(out)
end

function announce_and_queue(grabber::EGrabber, memory::NvidiaRdmaMemory)
    out = Ref{LibEGrabber.Eur_BufferIndexRange}()
    lock(grabber.buffer_lock)
    try
        _check(_egcall(Val(:announceAndQueueFEur_NvidiaRdmaMemory), grabber.handle, memory.handle, out), "announceAndQueue")
        bir = _adopt_buffer_index_range(out)
        grabber.buffers[bir] = memory
        return bir
    finally
        unlock(grabber.buffer_lock)
    end
end

function announce_and_queue(grabber::EGrabber, memory::DmaBufMemory)
    out = Ref{LibEGrabber.Eur_BufferIndexRange}()
    lock(grabber.buffer_lock)
    try
        _check(_egcall(Val(:announceAndQueueFEur_DmaBufMemory), grabber.handle, memory.handle, out), "announceAndQueue")
        bir = _adopt_buffer_index_range(out)
        grabber.buffers[bir] = memory
        return bir
    finally
        unlock(grabber.buffer_lock)
    end
end

_acquisition_queue_type(operation::Integer) = LibEGrabber.ACQ_QUEUE_TYPE(operation)

function flush_buffers(
    grabber::EGrabber;
    operation::Integer=LibEGrabber.ACQ_QUEUE_ALL_TO_INPUT,
)
    queue_type = _acquisition_queue_type(operation)
    _check(_egcall(Val(:flushBuffersFAQT), grabber.handle, queue_type), "flushBuffers")
    return nothing
end

function reset_buffer_queue(grabber::EGrabber, range::Union{BufferIndexRange,Nothing}=nothing)
    if range === nothing
        _check(_egcall(Val(:resetBufferQueue), grabber.handle), "resetBufferQueue")
    else
        _check(_egcall(Val(:resetBufferQueueFEur_BufferIndexRange), grabber.handle, range.handle), "resetBufferQueue")
    end
    return nothing
end

function queue(grabber::EGrabber, range::BufferIndexRange)
    _check(_egcall(Val(:queueFEur_BufferIndexRange), grabber.handle, range.handle), "queue")
    return nothing
end

function revoke(grabber::EGrabber, range::BufferIndexRange)
    _check(_egcall(Val(:revokeFEur_BufferIndexRange), grabber.handle, range.handle), "revoke")
    lock(grabber.buffer_lock)
    try
        delete!(grabber.buffers, range)
    finally
        unlock(grabber.buffer_lock)
    end
    return nothing
end

function realloc_buffers(grabber::EGrabber, buffer_count::Integer, buffer_size::Integer=0)
    out = Ref{LibEGrabber.Eur_BufferIndexRange}()
    _check(
        _egcall(Val(:reallocBuffersFss),
            grabber.handle,
            Csize_t(buffer_count),
            Csize_t(buffer_size),
            out,
        ),
        "reallocBuffers",
    )
    return _adopt_buffer_index_range(out)
end

start!(grabber::EGrabber; frame_count::UInt64=LibEGrabber.GENTL_INFINITE, control_remote_device::Bool=true) =
    _check(_egcall(Val(:startFu64b8), grabber.handle, frame_count, _to_bool8(control_remote_device)), "start")

stop!(grabber::EGrabber) = _check(_egcall(Val(:stop), grabber.handle), "stop")

function get_width(grabber::EGrabber)
    out = Ref{Csize_t}()
    _check(_egcall(Val(:getWidth), grabber.handle, out), "getWidth")
    return Int(out[])
end

function get_height(grabber::EGrabber)
    out = Ref{Csize_t}()
    _check(_egcall(Val(:getHeight), grabber.handle, out), "getHeight")
    return Int(out[])
end

function get_payload_size(grabber::EGrabber)
    out = Ref{Csize_t}()
    _check(_egcall(Val(:getPayloadSize), grabber.handle, out), "getPayloadSize")
    return Int(out[])
end

function get_pixel_format(grabber::EGrabber)
    return _with_std_string() do str
        _check(_egcall(Val(:getPixelFormat), grabber.handle, str), "getPixelFormat")
        _std_string_to_julia(str)
    end
end

function run_script(grabber::EGrabber, script::AbstractString)
    sys = Ref{LibEGrabber.PORT_HANDLE}()
    ifh = Ref{LibEGrabber.PORT_HANDLE}()
    dev = Ref{LibEGrabber.PORT_HANDLE}()
    rem = Ref{LibEGrabber.PORT_HANDLE}()
    ds = Ref{LibEGrabber.PORT_HANDLE}()
    _check(_egcall(Val(:getSystemPortFi), grabber.handle, Cint(0), sys), "systemPort")
    _check(_egcall(Val(:getInterfacePortFi), grabber.handle, Cint(0), ifh), "interfacePort")
    _check(_egcall(Val(:getDevicePortFi), grabber.handle, Cint(0), dev), "devicePort")
    _check(_egcall(Val(:getRemotePortFi), grabber.handle, Cint(0), rem), "remotePort")
    _check(_egcall(Val(:getStreamPortFi), grabber.handle, Cint(0), ds), "streamPort")
    port = ds[] != C_NULL ? ds[] : (dev[] != C_NULL ? dev[] : (ifh[] != C_NULL ? ifh[] : sys[]))
    _check(LibEGrabber.euEGenTL_genapiRunScriptFPHccp(grabber.gentl.handle, port, script), "genapiRunScript")
    return nothing
end

function interrupt_script(grabber::EGrabber, script_id::AbstractString)
    _check(LibEGrabber.euEGenTL_genapiInterruptScriptFccp(grabber.gentl.handle, script_id), "genapiInterruptScript")
    return nothing
end

function memento(grabber::EGrabber, text::AbstractString; verbosity::Integer=MEMENTO_VERBOSITY_INFO, kind::Integer=0)
    _check(_egcall(Val(:mementoFucucccp), grabber.handle, Cuchar(verbosity), Cuchar(kind), text), "memento")
    return nothing
end

memento_wave_up(grabber::EGrabber, id::Integer; kind::Integer=0) =
    _check(_egcall(Val(:mementoWaveUpFucuc), grabber.handle, Cuchar(kind), Cuchar(id)), "mementoWaveUp")

memento_wave_down(grabber::EGrabber, id::Integer; kind::Integer=0) =
    _check(_egcall(Val(:mementoWaveDownFucuc), grabber.handle, Cuchar(kind), Cuchar(id)), "mementoWaveDown")

memento_wave_reset(grabber::EGrabber, id::Integer; kind::Integer=0) =
    _check(_egcall(Val(:mementoWaveResetFucuc), grabber.handle, Cuchar(kind), Cuchar(id)), "mementoWaveReset")

memento_wave_value(grabber::EGrabber, id::Integer, value::Integer; kind::Integer=0) =
    _check(_egcall(Val(:mementoWaveValueFucucu64), grabber.handle, Cuchar(kind), Cuchar(id), UInt64(value)), "mementoWaveValue")

memento_wave_no_value(grabber::EGrabber, id::Integer; kind::Integer=0) =
    _check(_egcall(Val(:mementoWaveNoValueFucuc), grabber.handle, Cuchar(kind), Cuchar(id)), "mementoWaveNoValue")

function should_reannounce_buffers(grabber::EGrabber)
    out = Ref{LibEGrabber.bool8_t}()
    _check(_egcall(Val(:shouldReannounceBuffers), grabber.handle, out), "shouldReannounceBuffers")
    return out[] != 0
end

function should_realloc_buffers(grabber::EGrabber)
    out = Ref{LibEGrabber.bool8_t}()
    _check(_egcall(Val(:shouldReallocBuffers), grabber.handle, out), "shouldReallocBuffers")
    return out[] != 0
end

function _grabber_buffer_info_datatype(grabber::EGrabber, buffer_index::Integer, cmd::Integer)
    info = Ref{LibEGrabber.Eur_InfoCommandInfo}()
    _check(_egcall(Val(:getBufferInfoA_CINFOFsBIC), grabber.handle, Csize_t(buffer_index), Cint(cmd), info), "getBufferInfo")
    dt = _info_command_datatype(info[])
    LibEGrabber.euEurCINFO_destroy(info[])
    return dt
end

function get_buffer_info(grabber::EGrabber, buffer_index::Integer, cmd::Integer, info_datatype::Union{Nothing,Integer}=nothing)
    if info_datatype === nothing
        info_datatype = _grabber_buffer_info_datatype(grabber, buffer_index, cmd)
    end
    if info_datatype == LibEGrabber.INFO_DATATYPE_STRING
        return _with_std_string() do str
            _check(_egcall(Val(:getBufferInfoASsFsBIC), grabber.handle, Csize_t(buffer_index), Cint(cmd), str), "getBufferInfoString")
            _std_string_to_julia(str)
        end
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_STRINGLIST
        return _with_vector_std_string() do vec
            _check(_egcall(Val(:getBufferInfoASv_std_stringFsBIC), grabber.handle, Csize_t(buffer_index), Cint(cmd), vec), "getBufferInfoStringList")
            _vector_std_string_to_julia(vec)
        end
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_BUFFER
        return _with_vector_char() do vec
            _check(_egcall(Val(:getBufferInfoASvcFsBIC), grabber.handle, Csize_t(buffer_index), Cint(cmd), vec), "getBufferInfoBuffer")
            _vector_char_to_julia(vec)
        end
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_BOOL8
        out = Ref{LibEGrabber.bool8_t}()
        _check(_egcall(Val(:getBufferInfoAb8FsBIC), grabber.handle, Csize_t(buffer_index), Cint(cmd), out), "getBufferInfoBool")
        return out[] != 0
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_SIZET
        out = Ref{Csize_t}()
        _check(_egcall(Val(:getBufferInfoAsFsBIC), grabber.handle, Csize_t(buffer_index), Cint(cmd), out), "getBufferInfoSize")
        return Int(out[])
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_INT16
        out = Ref{Int16}()
        _check(_egcall(Val(:getBufferInfoAi16FsBIC), grabber.handle, Csize_t(buffer_index), Cint(cmd), out), "getBufferInfoInt16")
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_INT32
        out = Ref{Int32}()
        _check(_egcall(Val(:getBufferInfoAi32FsBIC), grabber.handle, Csize_t(buffer_index), Cint(cmd), out), "getBufferInfoInt32")
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_INT64
        out = Ref{Int64}()
        _check(_egcall(Val(:getBufferInfoAi64FsBIC), grabber.handle, Csize_t(buffer_index), Cint(cmd), out), "getBufferInfoInt64")
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_UINT16
        out = Ref{UInt16}()
        _check(_egcall(Val(:getBufferInfoAu16FsBIC), grabber.handle, Csize_t(buffer_index), Cint(cmd), out), "getBufferInfoUInt16")
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_UINT32
        out = Ref{UInt32}()
        _check(_egcall(Val(:getBufferInfoAu32FsBIC), grabber.handle, Csize_t(buffer_index), Cint(cmd), out), "getBufferInfoUInt32")
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_UINT64
        out = Ref{UInt64}()
        _check(_egcall(Val(:getBufferInfoAu64FsBIC), grabber.handle, Csize_t(buffer_index), Cint(cmd), out), "getBufferInfoUInt64")
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_FLOAT64
        out = Ref{Cdouble}()
        _check(_egcall(Val(:getBufferInfoAdFsBIC), grabber.handle, Csize_t(buffer_index), Cint(cmd), out), "getBufferInfoFloat64")
        return Float64(out[])
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_PTR
        out = Ref{Ptr{Cvoid}}()
        _check(_egcall(Val(:getBufferInfoAvptrFsBIC), grabber.handle, Csize_t(buffer_index), Cint(cmd), out), "getBufferInfoPtr")
        return out[]
    end
    throw(ArgumentError("unsupported info datatype $(info_datatype)"))
end

function get_buffer_data(grabber::EGrabber, buffer_index::Integer)
    out = Ref{LibEGrabber.Eur_NewBufferData}()
    _check(_egcall(Val(:getBufferDataFs), grabber.handle, Csize_t(buffer_index), out), "getBufferData")
    return NewBufferData(out[])
end

abstract type AbstractNewBufferData end

"""Owning NewBufferData container for the on-demand callback model."""
mutable struct NewBufferData <: AbstractNewBufferData
    ref::Base.RefValue{LibEGrabber.Eur_NewBufferData}
end

"A completion event borrowed for the duration of an eGrabber callback."
struct BorrowedNewBufferData <: AbstractNewBufferData
    handle::LibEGrabber.Eur_NewBufferData
end

_newbuffer_handle(data::NewBufferData) = data.ref[]
_newbuffer_handle(data::BorrowedNewBufferData) = data.handle

function _finalize!(data::NewBufferData)
    data.ref[] == C_NULL && return _ok_rc
    handle = data.ref[]
    data.ref[] = _null_pointer(typeof(handle))
    return LibEGrabber.euNewBufferData_destroy(handle)
end

function Base.close(data::NewBufferData)
    _check(_finalize!(data), "NewBufferData.destroy")
    return nothing
end

function NewBufferData()
    out = Ref{LibEGrabber.Eur_NewBufferData}()
    _check(LibEGrabber.euNewBufferData_create(out), "NewBufferData")
    obj = NewBufferData(out)
    finalizer(_finalize!, obj)
    return obj
end

function NewBufferData(handle::LibEGrabber.Eur_NewBufferData)
    obj = NewBufferData(Ref(handle))
    finalizer(_finalize!, obj)
    return obj
end

function _newbuffer_data_struct(nbd::AbstractNewBufferData)
    ptr = Ref{Ptr{LibEGrabber.Euresys_NewBufferData_s}}()
    _check(LibEGrabber.euNewBufferDataANewBufferData(_newbuffer_handle(nbd), ptr), "NewBufferData.view")
    return unsafe_load(ptr[])
end

function Base.getproperty(nbd::NewBufferData, name::Symbol)
    if name === :ref
        return getfield(nbd, :ref)
    end
    data = _newbuffer_data_struct(nbd)
    return getproperty(data, name)
end

Base.getproperty(nbd::BorrowedNewBufferData, name::Symbol) =
    name === :handle ? getfield(nbd, :handle) : getproperty(_newbuffer_data_struct(nbd), name)

"""Return typed application data associated with a completed-buffer event."""
get_user_data(nbd::AbstractNewBufferData, ::Type{T}) where {T} =
    _load_user_data(nbd.userPointer, T)

"""Pop into a preallocated NewBufferData (zero allocations)."""
function pop!(grabber::EGrabber, nbd::NewBufferData; timeout::UInt64=LibEGrabber.GENTL_INFINITE)
    _check(_egcall(Val(:popFu64), grabber.handle, timeout, nbd.ref), "pop")
    return nbd
end

"""Pop a new buffer event and return a NewBufferData object (allocating)."""
function pop(grabber::EGrabber; timeout::UInt64=LibEGrabber.GENTL_INFINITE)
    nbd = NewBufferData()
    pop!(grabber, nbd, timeout=timeout)
    return nbd
end

cancel_pop(grabber::EGrabber) = _check(_egcall(Val(:cancelPop), grabber.handle), "cancelPop")

"""Buffer wrapper around Eur_Buffer (use grab! for zero allocations)."""
mutable struct Buffer{GrabberType<:EGrabber}
    ref::Base.RefValue{LibEGrabber.Eur_Buffer}
    grabber::GrabberType
    nbd::NewBufferData
    pushed::Bool
    owns_nbd::Bool
end

function _finalize!(buffer::Buffer)
    rc = _ok_rc
    if buffer.ref[] != C_NULL
        handle = buffer.ref[]
        buffer.ref[] = _null_pointer(typeof(handle))
        rc = LibEGrabber.euBuffer_destroy(handle)
    end
    if buffer.owns_nbd
        buffer.owns_nbd = false
        nbd_rc = _finalize!(buffer.nbd)
        rc == _ok_rc && (rc = nbd_rc)
    end
    return rc
end

function Base.close(buffer::Buffer)
    _check(_finalize!(buffer), "Buffer.destroy")
    return nothing
end

"""
    Buffer(grabber; nbd=nothing, timeout=GENTL_INFINITE, acquire=true)

Create a reusable eGrabber buffer lease. With `acquire=true`, wait for and bind
the next completed buffer. With `acquire=false`, create an unbound lease for a
later allocation-free [`bind!`](@ref) call.
"""
function Buffer(
    grabber::EGrabber;
    nbd::Union{Nothing,NewBufferData}=nothing,
    timeout::UInt64=LibEGrabber.GENTL_INFINITE,
    acquire::Bool=true,
)
    owns_nbd = nbd === nothing
    event = owns_nbd ? NewBufferData() : nbd
    out = Ref{LibEGrabber.Eur_Buffer}(C_NULL)
    try
        if acquire
            pop!(grabber, event, timeout=timeout)
            _check(LibEGrabber.euBuffer_createFEur_NewBufferData(event.ref[], out), "Buffer.create")
        end
    catch
        owns_nbd && close(event)
        rethrow()
    end
    obj = Buffer(out, grabber, event, !acquire, owns_nbd)
    finalizer(_finalize!, obj)
    return obj
end

function Buffer(f::Function, grabber::EGrabber; kwargs...)
    buffer = Buffer(grabber; kwargs...)
    try
        return f(buffer)
    finally
        close(buffer)
    end
end

"""
    bind!(buffer, grabber, event)

Bind a reusable lease to an already-popped completion event without allocating.
The previous lease must already have been returned with [`push!`](@ref).
"""
function bind!(
    buffer::Buffer{GrabberType},
    grabber::GrabberType,
    event::AbstractNewBufferData,
) where {GrabberType}
    !buffer.pushed && throw(
        InvalidStateException("the current buffer lease has not been pushed", :not_pushed),
    )
    if buffer.ref[] != C_NULL
        handle = buffer.ref[]
        buffer.ref[] = _null_pointer(typeof(handle))
        _check(LibEGrabber.euBuffer_destroy(handle), "Buffer.destroy")
    end
    try
        _check(
            LibEGrabber.euBuffer_createFEur_NewBufferData(_newbuffer_handle(event), buffer.ref),
            "Buffer.bind",
        )
    catch
        buffer.pushed = true
        rethrow()
    end
    buffer.grabber = grabber
    buffer.pushed = false
    return buffer
end

"""Rebind a Buffer to the next completed buffer (zero allocations)."""
function grab!(buffer::Buffer, grabber::EGrabber; timeout::UInt64=LibEGrabber.GENTL_INFINITE)
    pop!(grabber, buffer.nbd, timeout=timeout)
    return bind!(buffer, grabber, buffer.nbd)
end

function push!(buffer::Buffer)
    buffer.pushed && return buffer
    buffer.ref[] != C_NULL || throw(
        InvalidStateException("the buffer lease is not bound", :unbound),
    )
    _check(LibEGrabber.euBuffer_pushFEurEGBase(buffer.ref[], buffer.grabber.handle), "Buffer.push")
    buffer.pushed = true
    return buffer
end

function Base.getproperty(buffer::Buffer, name::Symbol)
    if name === :pixels
        return get_pixels(buffer)
    end
    return getfield(buffer, name)
end

function _buffer_info_datatype(buffer::Buffer, cmd::Integer)
    info = Ref{LibEGrabber.Eur_InfoCommandInfo}()
    _check(LibEGrabber.euBuffer_getInfoA_CINFOFEurEGBaseBIC(buffer.ref[], buffer.grabber.handle, Cint(cmd), info), "buffer.getInfo")
    dt = _info_command_datatype(info[])
    LibEGrabber.euEurCINFO_destroy(info[])
    return dt
end

function get_info(buffer::Buffer, cmd::Union{Nothing,Integer}=nothing, info_datatype::Union{Nothing,Integer}=nothing)
    if cmd === nothing
        return buffer_info(buffer)
    end
    if info_datatype === nothing
        info_datatype = _buffer_info_datatype(buffer, cmd)
    end
    if info_datatype == LibEGrabber.INFO_DATATYPE_STRING
        return _with_std_string() do str
            _check(LibEGrabber.euBuffer_getInfoASsFEurEGBaseBIC(buffer.ref[], buffer.grabber.handle, Cint(cmd), str), "buffer.getInfoString")
            _std_string_to_julia(str)
        end
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_STRINGLIST
        return _with_vector_std_string() do vec
            _check(LibEGrabber.euBuffer_getInfoASv_std_stringFEurEGBaseBIC(buffer.ref[], buffer.grabber.handle, Cint(cmd), vec), "buffer.getInfoStringList")
            _vector_std_string_to_julia(vec)
        end
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_BUFFER
        return _with_vector_char() do vec
            _check(LibEGrabber.euBuffer_getInfoASvcFEurEGBaseBIC(buffer.ref[], buffer.grabber.handle, Cint(cmd), vec), "buffer.getInfoBuffer")
            _vector_char_to_julia(vec)
        end
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_BOOL8
        out = Ref{LibEGrabber.bool8_t}()
        _check(LibEGrabber.euBuffer_getInfoAb8FEurEGBaseBIC(buffer.ref[], buffer.grabber.handle, Cint(cmd), out), "buffer.getInfoBool")
        return out[] != 0
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_SIZET
        out = Ref{Csize_t}()
        _check(LibEGrabber.euBuffer_getInfoAsFEurEGBaseBIC(buffer.ref[], buffer.grabber.handle, Cint(cmd), out), "buffer.getInfoSize")
        return Int(out[])
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_INT16
        out = Ref{Int16}()
        _check(LibEGrabber.euBuffer_getInfoAi16FEurEGBaseBIC(buffer.ref[], buffer.grabber.handle, Cint(cmd), out), "buffer.getInfoInt16")
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_INT32
        out = Ref{Int32}()
        _check(LibEGrabber.euBuffer_getInfoAi32FEurEGBaseBIC(buffer.ref[], buffer.grabber.handle, Cint(cmd), out), "buffer.getInfoInt32")
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_INT64
        out = Ref{Int64}()
        _check(LibEGrabber.euBuffer_getInfoAi64FEurEGBaseBIC(buffer.ref[], buffer.grabber.handle, Cint(cmd), out), "buffer.getInfoInt64")
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_UINT16
        out = Ref{UInt16}()
        _check(LibEGrabber.euBuffer_getInfoAu16FEurEGBaseBIC(buffer.ref[], buffer.grabber.handle, Cint(cmd), out), "buffer.getInfoUInt16")
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_UINT32
        out = Ref{UInt32}()
        _check(LibEGrabber.euBuffer_getInfoAu32FEurEGBaseBIC(buffer.ref[], buffer.grabber.handle, Cint(cmd), out), "buffer.getInfoUInt32")
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_UINT64
        out = Ref{UInt64}()
        _check(LibEGrabber.euBuffer_getInfoAu64FEurEGBaseBIC(buffer.ref[], buffer.grabber.handle, Cint(cmd), out), "buffer.getInfoUInt64")
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_FLOAT64
        out = Ref{Cdouble}()
        _check(LibEGrabber.euBuffer_getInfoAdFEurEGBaseBIC(buffer.ref[], buffer.grabber.handle, Cint(cmd), out), "buffer.getInfoFloat64")
        return Float64(out[])
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_PTR
        out = Ref{Ptr{Cvoid}}()
        _check(LibEGrabber.euBuffer_getInfoAvptrFEurEGBaseBIC(buffer.ref[], buffer.grabber.handle, Cint(cmd), out), "buffer.getInfoPtr")
        return out[]
    end
    throw(ArgumentError("unsupported info datatype $(info_datatype)"))
end

function get_user_pointer(buffer::Buffer)
    out = Ref{Ptr{Cvoid}}()
    _check(LibEGrabber.euBuffer_getUserPointer(buffer.ref[], out), "buffer.getUserPointer")
    return out[]
end

"""Return typed application data associated with `buffer`."""
get_user_data(buffer::Buffer, ::Type{T}) where {T} =
    _load_user_data(get_user_pointer(buffer), T)

function get_pixels(buffer::Buffer; cmd::LibEGrabber.BUFFER_INFO_CMD=LibEGrabber.BUFFER_INFO_DATA_SIZE, size::Union{Nothing,Integer}=nothing)
    bytes = size === nothing ? get_info(buffer, cmd, LibEGrabber.INFO_DATATYPE_SIZET) : size
    ptr = get_info(buffer, LibEGrabber.BUFFER_INFO_BASE, LibEGrabber.INFO_DATATYPE_PTR)
    return unsafe_wrap(Vector{UInt8}, Ptr{UInt8}(ptr), bytes; own=false)
end

function _buffer_ic_in(buffer::Buffer)
    width = get_info(buffer, LibEGrabber.BUFFER_INFO_WIDTH, LibEGrabber.INFO_DATATYPE_SIZET)
    height = get_info(buffer, LibEGrabber.BUFFER_INFO_DELIVERED_IMAGEHEIGHT, LibEGrabber.INFO_DATATYPE_SIZET)
    base = get_info(buffer, LibEGrabber.BUFFER_INFO_BASE, LibEGrabber.INFO_DATATYPE_PTR)
    pf = get_info(buffer, LibEGrabber.BUFFER_INFO_PIXELFORMAT, LibEGrabber.INFO_DATATYPE_UINT64)
    fmt = image_get_pixel_format(buffer.grabber.gentl, UInt64(pf))
    size = get_info(buffer, LibEGrabber.BUFFER_INFO_SIZE, LibEGrabber.INFO_DATATYPE_SIZET)
    line_pitch = get_info(buffer, LibEGrabber.BUFFER_INFO_CUSTOM_LINE_PITCH, LibEGrabber.INFO_DATATYPE_SIZET)
    return ImageConvertInput(width, height, base, fmt; buffer_size=size, line_pitch=line_pitch)
end

function save_to_disk(buffer::Buffer, filepath::AbstractString; index::Union{Nothing,Integer}=nothing, params::Union{Nothing,ImageSaveToDiskParams}=nothing)
    input = _buffer_ic_in(buffer)
    image_save_to_disk(buffer.grabber.gentl, input, filepath; index=index, params=params)
    return nothing
end

mutable struct ConvertedBuffer
    gentl::EGenTL
    width::Int
    height::Int
    format::String
    line_pitch::Union{Nothing,Int}
    pixels::Vector{UInt8}
    ic_in::Union{Nothing,ImageConvertInput}
end

function ConvertedBuffer(gentl::EGenTL, width::Integer, height::Integer, format::AbstractString; line_pitch::Union{Nothing,Integer}=nothing)
    fmt = String(format)
    size = Int(width) * Int(height) * Int(image_get_bytes_per_pixel(gentl, fmt))
    pixels = Vector{UInt8}(undef, size)
    return ConvertedBuffer(gentl, Int(width), Int(height), fmt, line_pitch === nothing ? nothing : Int(line_pitch), pixels, nothing)
end

function _converted_ic_in(buf::ConvertedBuffer)
    if buf.ic_in === nothing
        buf.ic_in = ImageConvertInput(buf.width, buf.height, pointer(buf.pixels), buf.format; buffer_size=length(buf.pixels), line_pitch=buf.line_pitch === nothing ? nothing : buf.line_pitch)
    end
    return buf.ic_in
end

function converted_buffer_address(buf::ConvertedBuffer)
    return pointer(buf.pixels)
end

function converted_buffer_size(buf::ConvertedBuffer)
    return length(buf.pixels)
end

function save_to_disk(buf::ConvertedBuffer, filepath::AbstractString; index::Union{Nothing,Integer}=nothing, params::Union{Nothing,ImageSaveToDiskParams}=nothing)
    image_save_to_disk(buf.gentl, _converted_ic_in(buf), filepath; index=index, params=params)
    return nothing
end

function convert(buffer::Buffer, out_fmt::AbstractString; config::Integer=LibEGrabber.IMAGE_CONVERT_OUTPUT_CONFIG_DEFAULT, quality::Integer=0, roi::Union{Nothing,ImageConvertROI}=nothing)
    input = _buffer_ic_in(buffer)
    out_pitch = Int(input.value.width) * Int(image_get_bytes_per_pixel(buffer.grabber.gentl, out_fmt))
    converted = ConvertedBuffer(buffer.grabber.gentl, Int(input.value.width), Int(input.value.height), out_fmt; line_pitch=out_pitch)
    output = ImageConvertOutput(Int(input.value.width), Int(input.value.height), pointer(converted.pixels), out_fmt, config, LibEGrabber.IMAGE_CONVERT_OUTPUT_OPERATION_COPY; quality=quality)
    image_convert(buffer.grabber.gentl, input, output; roi=roi)
    return converted
end

"""Reusable storage for buffer metadata; omit pixel-format copying on allocation-sensitive paths."""
mutable struct BufferInfoView
    ref::Base.RefValue{LibEGrabber.cBufferInfo_s}
    info_ref::Base.RefValue{LibEGrabber.Eur_BufferInfo}
    pixel_format::String
end

function BufferInfoView()
    return BufferInfoView(Ref{LibEGrabber.cBufferInfo_s}(), Ref{LibEGrabber.Eur_BufferInfo}(), "")
end

"""
    buffer_info!(view, buffer; copy_pixel_format=true)

Update reusable buffer metadata. Set `copy_pixel_format=false` on a warmed
acquisition hot path to avoid constructing a `String`; query or cache the pixel
format outside that path instead.
"""
function buffer_info!(view::BufferInfoView, buffer::Buffer; copy_pixel_format::Bool=true)
    _check(LibEGrabber.euBuffer_getInfoFEurEGBase(buffer.ref[], buffer.grabber.handle, view.info_ref), "Buffer.info")
    try
        _check(LibEGrabber.eufrom_box_Eur_BufferInfoFcBufferInfo_p(view.info_ref[], view.ref), "BufferInfo.unbox")
        data = view.ref[]
        view.pixel_format = if copy_pixel_format && data.pixelFormat != C_NULL && data.pixelFormatSize != 0
            unsafe_string(Ptr{UInt8}(data.pixelFormat), Int(data.pixelFormatSize))
        else
            ""
        end
        info_storage = view.ref
        GC.@preserve info_storage begin
            data_ptr = Base.unsafe_convert(Ptr{LibEGrabber.cBufferInfo_s}, info_storage)
            unsafe_store!(data_ptr.pixelFormat, Cstring(C_NULL))
            unsafe_store!(data_ptr.pixelFormatSize, zero(Csize_t))
        end
    finally
        LibEGrabber.euBufferInfo_destroy(view.info_ref[])
        view.info_ref[] = _null_pointer(LibEGrabber.Eur_BufferInfo)
    end
    return view
end

buffer_ptr(view::BufferInfoView) = view.ref[].base

buffer_size(view::BufferInfoView) = view.ref[].size

buffer_line_pitch(view::BufferInfoView) = view.ref[].linePitch

buffer_width(view::BufferInfoView) = view.ref[].width

buffer_delivered_height(view::BufferInfoView) = view.ref[].deliveredHeight

buffer_bits_per_pixel(view::BufferInfoView) = view.ref[].bitsPerPixel

struct BufferInfo
    data::LibEGrabber.cBufferInfo_s
    pixel_format::String
end

function buffer_info(buffer::Buffer)
    view = BufferInfoView()
    buffer_info!(view, buffer)
    return BufferInfo(view.ref[], view.pixel_format)
end

buffer_ptr(info::BufferInfo) = info.data.base
buffer_size(info::BufferInfo) = info.data.size
buffer_line_pitch(info::BufferInfo) = info.data.linePitch
buffer_width(info::BufferInfo) = info.data.width
buffer_delivered_height(info::BufferInfo) = info.data.deliveredHeight
buffer_bits_per_pixel(info::BufferInfo) = info.data.bitsPerPixel

function buffer_pixel_format(info::BufferInfo)
    return info.pixel_format
end

function buffer_pixel_format(view::BufferInfoView)
    return view.pixel_format
end

mutable struct IoToolboxData
    handle::LibEGrabber.Eur_IoToolboxData
    data::LibEGrabber.Euresys_IoToolboxData_s
end

mutable struct CicData
    handle::LibEGrabber.Eur_CicData
    data::LibEGrabber.Euresys_CicData_s
end

mutable struct DataStreamData
    handle::LibEGrabber.Eur_DataStreamData
    data::LibEGrabber.Euresys_DataStreamData_s
end

"Data-stream event value borrowed for the duration of an eGrabber callback."
struct BorrowedDataStreamData
    data::LibEGrabber.Euresys_DataStreamData_s
end

mutable struct CxpInterfaceData
    handle::LibEGrabber.Eur_CxpInterfaceData
    data::LibEGrabber.Euresys_CxpInterfaceData_s
end

mutable struct DeviceErrorData
    handle::LibEGrabber.Eur_DeviceErrorData
    data::LibEGrabber.Euresys_DeviceErrorData_s
end

mutable struct CxpDeviceData
    handle::LibEGrabber.Eur_CxpDeviceData
    data::LibEGrabber.Euresys_CxpDeviceData_s
end

mutable struct RemoteDeviceData
    handle::LibEGrabber.Eur_RemoteDeviceData
    data::LibEGrabber.Euresys_RemoteDeviceData_s
end

const _OwnedEventData = Union{
    IoToolboxData,
    CicData,
    DataStreamData,
    CxpInterfaceData,
    DeviceErrorData,
    CxpDeviceData,
    RemoteDeviceData,
}

_destroy_event(handle::LibEGrabber.Eur_IoToolboxData) = LibEGrabber.euIoToolboxData_destroy(handle)
_destroy_event(handle::LibEGrabber.Eur_CicData) = LibEGrabber.euCicData_destroy(handle)
_destroy_event(handle::LibEGrabber.Eur_DataStreamData) = LibEGrabber.euDataStreamData_destroy(handle)
_destroy_event(handle::LibEGrabber.Eur_CxpInterfaceData) = LibEGrabber.euCxpInterfaceData_destroy(handle)
_destroy_event(handle::LibEGrabber.Eur_DeviceErrorData) = LibEGrabber.euDeviceErrorData_destroy(handle)
_destroy_event(handle::LibEGrabber.Eur_CxpDeviceData) = LibEGrabber.euCxpDeviceData_destroy(handle)
_destroy_event(handle::LibEGrabber.Eur_RemoteDeviceData) = LibEGrabber.euRemoteDeviceData_destroy(handle)

function _finalize!(event::_OwnedEventData)
    event.handle == C_NULL && return _ok_rc
    handle = event.handle
    event.handle = _null_pointer(typeof(handle))
    return _destroy_event(handle)
end

function Base.close(event::_OwnedEventData)
    _check(_finalize!(event), "event data destroy")
    return nothing
end

function Base.getproperty(event::IoToolboxData, name::Symbol)
    name === :handle && return getfield(event, :handle)
    name === :data && return getfield(event, :data)
    return getproperty(event.data, name)
end

function Base.getproperty(event::CicData, name::Symbol)
    name === :handle && return getfield(event, :handle)
    name === :data && return getfield(event, :data)
    return getproperty(event.data, name)
end

function Base.getproperty(event::DataStreamData, name::Symbol)
    name === :handle && return getfield(event, :handle)
    name === :data && return getfield(event, :data)
    return getproperty(event.data, name)
end

function Base.getproperty(event::BorrowedDataStreamData, name::Symbol)
    name === :data && return getfield(event, :data)
    return getproperty(event.data, name)
end

function Base.getproperty(event::CxpInterfaceData, name::Symbol)
    name === :handle && return getfield(event, :handle)
    name === :data && return getfield(event, :data)
    return getproperty(event.data, name)
end

function Base.getproperty(event::DeviceErrorData, name::Symbol)
    name === :handle && return getfield(event, :handle)
    name === :data && return getfield(event, :data)
    return getproperty(event.data, name)
end

function Base.getproperty(event::CxpDeviceData, name::Symbol)
    name === :handle && return getfield(event, :handle)
    name === :data && return getfield(event, :data)
    return getproperty(event.data, name)
end

function Base.getproperty(event::RemoteDeviceData, name::Symbol)
    name === :handle && return getfield(event, :handle)
    name === :data && return getfield(event, :data)
    return getproperty(event.data, name)
end

function _wrap_iotoolbox_data(handle::LibEGrabber.Eur_IoToolboxData)
    ptr = Ref{Ptr{LibEGrabber.Euresys_IoToolboxData_s}}()
    _check(LibEGrabber.euIoToolboxDataAIoToolboxData(handle, ptr), "IoToolboxData")
    data = unsafe_load(ptr[])
    obj = IoToolboxData(handle, data)
    finalizer(_finalize!, obj)
    return obj
end

function _wrap_cic_data(handle::LibEGrabber.Eur_CicData)
    ptr = Ref{Ptr{LibEGrabber.Euresys_CicData_s}}()
    _check(LibEGrabber.euCicDataACicData(handle, ptr), "CicData")
    data = unsafe_load(ptr[])
    obj = CicData(handle, data)
    finalizer(_finalize!, obj)
    return obj
end

function _wrap_datastream_data(handle::LibEGrabber.Eur_DataStreamData)
    ptr = Ref{Ptr{LibEGrabber.Euresys_DataStreamData_s}}()
    _check(LibEGrabber.euDataStreamDataADataStreamData(handle, ptr), "DataStreamData")
    data = unsafe_load(ptr[])
    obj = DataStreamData(handle, data)
    finalizer(_finalize!, obj)
    return obj
end

function _wrap_cxp_interface_data(handle::LibEGrabber.Eur_CxpInterfaceData)
    ptr = Ref{Ptr{LibEGrabber.Euresys_CxpInterfaceData_s}}()
    _check(LibEGrabber.euCxpInterfaceDataACxpInterfaceData(handle, ptr), "CxpInterfaceData")
    data = unsafe_load(ptr[])
    obj = CxpInterfaceData(handle, data)
    finalizer(_finalize!, obj)
    return obj
end

function _wrap_device_error_data(handle::LibEGrabber.Eur_DeviceErrorData)
    ptr = Ref{Ptr{LibEGrabber.Euresys_DeviceErrorData_s}}()
    _check(LibEGrabber.euDeviceErrorDataADeviceErrorData(handle, ptr), "DeviceErrorData")
    data = unsafe_load(ptr[])
    obj = DeviceErrorData(handle, data)
    finalizer(_finalize!, obj)
    return obj
end

function _wrap_cxp_device_data(handle::LibEGrabber.Eur_CxpDeviceData)
    ptr = Ref{Ptr{LibEGrabber.Euresys_CxpDeviceData_s}}()
    _check(LibEGrabber.euCxpDeviceDataACxpDeviceData(handle, ptr), "CxpDeviceData")
    data = unsafe_load(ptr[])
    obj = CxpDeviceData(handle, data)
    finalizer(_finalize!, obj)
    return obj
end

function _wrap_remote_device_data(handle::LibEGrabber.Eur_RemoteDeviceData)
    ptr = Ref{Ptr{LibEGrabber.Euresys_RemoteDeviceData_s}}()
    _check(LibEGrabber.euRemoteDeviceDataARemoteDeviceData(handle, ptr), "RemoteDeviceData")
    data = unsafe_load(ptr[])
    obj = RemoteDeviceData(handle, data)
    finalizer(_finalize!, obj)
    return obj
end

_event_symbol(event::Symbol) = event
_event_symbol(event::AbstractString) = Symbol(event)
_event_symbol(event::DataType) = Symbol(nameof(event))
_event_symbol(event) = throw(ArgumentError("unsupported event type"))

const _EVENT_ORDER = [
    :NewBufferData,
    :IoToolboxData,
    :CicData,
    :DataStreamData,
    :CxpInterfaceData,
    :DeviceErrorData,
    :CxpDeviceData,
    :RemoteDeviceData,
]

const _EVENT_FILTER_CACHE = Dict{Symbol, Csize_t}()

function _event_filter(event::Symbol)
    cached = get(_EVENT_FILTER_CACHE, event, nothing)
    cached === nothing || return cached
    out = Ref{Csize_t}()
    if event === :NewBufferData
        _check(LibEGrabber.eugetEventFilterONewBufferData(out), "eventFilter.NewBufferData")
    elseif event === :IoToolboxData
        _check(LibEGrabber.eugetEventFilterOIoToolboxData(out), "eventFilter.IoToolboxData")
    elseif event === :CicData
        _check(LibEGrabber.eugetEventFilterOCicData(out), "eventFilter.CicData")
    elseif event === :DataStreamData
        _check(LibEGrabber.eugetEventFilterODataStreamData(out), "eventFilter.DataStreamData")
    elseif event === :CxpInterfaceData
        _check(LibEGrabber.eugetEventFilterOCxpInterfaceData(out), "eventFilter.CxpInterfaceData")
    elseif event === :DeviceErrorData
        _check(LibEGrabber.eugetEventFilterODeviceErrorData(out), "eventFilter.DeviceErrorData")
    elseif event === :CxpDeviceData
        _check(LibEGrabber.eugetEventFilterOCxpDeviceData(out), "eventFilter.CxpDeviceData")
    elseif event === :RemoteDeviceData
        _check(LibEGrabber.eugetEventFilterORemoteDeviceData(out), "eventFilter.RemoteDeviceData")
    else
        throw(ArgumentError("unknown event $(event)"))
    end
    _EVENT_FILTER_CACHE[event] = out[]
    return out[]
end

function _events_to_filter(events::Vector{Any})
    filter = Csize_t(0)
    for event in events
        sym = _event_symbol(event)
        sym == :Any && throw(ArgumentError("Any not allowed in filter list"))
        sym == :All && throw(ArgumentError("All not allowed in filter list"))
        filter |= _event_filter(sym)
    end
    return filter
end

function _wrap_event_data(event::Symbol, handle)
    if event === :NewBufferData
        return NewBufferData(handle)
    elseif event === :IoToolboxData
        return _wrap_iotoolbox_data(handle)
    elseif event === :CicData
        return _wrap_cic_data(handle)
    elseif event === :DataStreamData
        return _wrap_datastream_data(handle)
    elseif event === :CxpInterfaceData
        return _wrap_cxp_interface_data(handle)
    elseif event === :DeviceErrorData
        return _wrap_device_error_data(handle)
    elseif event === :CxpDeviceData
        return _wrap_cxp_device_data(handle)
    elseif event === :RemoteDeviceData
        return _wrap_remote_device_data(handle)
    end
    throw(ArgumentError("unknown event $(event)"))
end

function _dispatch_event(ctx::Ptr{Cvoid}, event::Symbol, handle)
    grabber = unsafe_pointer_to_objref(ctx)::EGrabber
    entry = get(grabber.contexts, event, nothing)
    entry === nothing && return
    callback, user_ctx = entry
    event_data = _wrap_event_data(event, handle)
    try
        grabber.callback_failures[Threads.threadid()] = nothing
        callback(grabber, event_data, user_ctx)
    catch err
        grabber.callback_failures[Threads.threadid()] = err
    end
    return nothing
end

mutable struct NewBufferCallbackRegistration{GrabberType,CallbackType,ContextType}
    grabber::GrabberType
    callback::CallbackType
    context::ContextType
end

mutable struct DataStreamCallbackRegistration{GrabberType,CallbackType,ContextType}
    grabber::GrabberType
    callback::CallbackType
    context::ContextType
end

function _record_callback_failure!(grabber::EGrabber, event::Symbol, error)
    try
        lock(grabber.callback_lock) do
            grabber.callback_failures[event] = error
        end
    catch
    end
    return nothing
end

function _record_callback_exception!(grabber::EGrabber, event::Symbol, error)
    if callback_model(grabber) === CallbackOnDemand
        grabber.callback_failures[Threads.threadid()] = error
    else
        _record_callback_failure!(grabber, event, error)
    end
    return nothing
end

function _newbuffer_event_cb(
    ::LibEGrabber.Eur_EGrabberBase,
    handle::LibEGrabber.Eur_NewBufferData,
    registration::NewBufferCallbackRegistration,
)
    event = BorrowedNewBufferData(handle)
    try
        registration.callback(registration.grabber, event, registration.context)
    catch error
        _record_callback_exception!(registration.grabber, :NewBufferData, error)
    finally
        try
            LibEGrabber.euNewBufferData_destroy(handle)
        catch error
            _record_callback_exception!(registration.grabber, :NewBufferData, error)
        end
    end
    return nothing
end

function _datastream_event_cb(
    ::LibEGrabber.Eur_EGrabberBase,
    handle::LibEGrabber.Eur_DataStreamData,
    registration::DataStreamCallbackRegistration,
)
    try
        pointer = Ref{Ptr{LibEGrabber.Euresys_DataStreamData_s}}()
        _check(
            LibEGrabber.euDataStreamDataADataStreamData(handle, pointer),
            "DataStreamData",
        )
        event = BorrowedDataStreamData(unsafe_load(pointer[]))
        registration.callback(registration.grabber, event, registration.context)
    catch error
        _record_callback_exception!(registration.grabber, :DataStreamData, error)
    finally
        try
            LibEGrabber.euDataStreamData_destroy(handle)
        catch error
            _record_callback_exception!(registration.grabber, :DataStreamData, error)
        end
    end
    return nothing
end

function _datastream_callback_pointer(::Registration) where {Registration<:DataStreamCallbackRegistration}
    return @cfunction(
        _datastream_event_cb,
        Cvoid,
        (
            LibEGrabber.Eur_EGrabberBase,
            LibEGrabber.Eur_DataStreamData,
            Ref{Registration},
        ),
    )
end

function _newbuffer_callback_pointer(::Registration) where {Registration<:NewBufferCallbackRegistration}
    return @cfunction(
        _newbuffer_event_cb,
        Cvoid,
        (
            LibEGrabber.Eur_EGrabberBase,
            LibEGrabber.Eur_NewBufferData,
            Ref{Registration},
        ),
    )
end

function _iotoolbox_event_cb(::LibEGrabber.Eur_EGrabberBase, handle::LibEGrabber.Eur_IoToolboxData, ctx::Ptr{Cvoid})
    _dispatch_event(ctx, :IoToolboxData, handle)
end

function _cic_event_cb(::LibEGrabber.Eur_EGrabberBase, handle::LibEGrabber.Eur_CicData, ctx::Ptr{Cvoid})
    _dispatch_event(ctx, :CicData, handle)
end

function _cxpinterface_event_cb(::LibEGrabber.Eur_EGrabberBase, handle::LibEGrabber.Eur_CxpInterfaceData, ctx::Ptr{Cvoid})
    _dispatch_event(ctx, :CxpInterfaceData, handle)
end

function _deviceerror_event_cb(::LibEGrabber.Eur_EGrabberBase, handle::LibEGrabber.Eur_DeviceErrorData, ctx::Ptr{Cvoid})
    _dispatch_event(ctx, :DeviceErrorData, handle)
end

function _cxpdevice_event_cb(::LibEGrabber.Eur_EGrabberBase, handle::LibEGrabber.Eur_CxpDeviceData, ctx::Ptr{Cvoid})
    _dispatch_event(ctx, :CxpDeviceData, handle)
end

function _remotedevice_event_cb(::LibEGrabber.Eur_EGrabberBase, handle::LibEGrabber.Eur_RemoteDeviceData, ctx::Ptr{Cvoid})
    _dispatch_event(ctx, :RemoteDeviceData, handle)
end

const _IOTOOLBOX_CB = @cfunction(_iotoolbox_event_cb, Cvoid, (LibEGrabber.Eur_EGrabberBase, LibEGrabber.Eur_IoToolboxData, Ptr{Cvoid}))
const _CIC_CB = @cfunction(_cic_event_cb, Cvoid, (LibEGrabber.Eur_EGrabberBase, LibEGrabber.Eur_CicData, Ptr{Cvoid}))
const _CXPINTERFACE_CB = @cfunction(_cxpinterface_event_cb, Cvoid, (LibEGrabber.Eur_EGrabberBase, LibEGrabber.Eur_CxpInterfaceData, Ptr{Cvoid}))
const _DEVICEERROR_CB = @cfunction(_deviceerror_event_cb, Cvoid, (LibEGrabber.Eur_EGrabberBase, LibEGrabber.Eur_DeviceErrorData, Ptr{Cvoid}))
const _CXPDEVICE_CB = @cfunction(_cxpdevice_event_cb, Cvoid, (LibEGrabber.Eur_EGrabberBase, LibEGrabber.Eur_CxpDeviceData, Ptr{Cvoid}))
const _REMOTEDEVICE_CB = @cfunction(_remotedevice_event_cb, Cvoid, (LibEGrabber.Eur_EGrabberBase, LibEGrabber.Eur_RemoteDeviceData, Ptr{Cvoid}))

const _EVENT_CALLBACK_PTRS = Dict{Symbol, Ptr{Cvoid}}(
    :IoToolboxData => _IOTOOLBOX_CB,
    :CicData => _CIC_CB,
    :CxpInterfaceData => _CXPINTERFACE_CB,
    :DeviceErrorData => _DEVICEERROR_CB,
    :CxpDeviceData => _CXPDEVICE_CB,
    :RemoteDeviceData => _REMOTEDEVICE_CB,
)

function register_callback(grabber::EGrabber, event, callback=nothing; context=nothing)
    sym = _event_symbol(event)
    if sym === :NewBufferData
        if callback === nothing
            _check(
                _egcall(
                    Val(:setNewBufferEventCallbackF_NBECallbackvp),
                    grabber.handle,
                    C_NULL,
                    C_NULL,
                ),
                "setNewBufferEventCallback",
            )
            delete!(grabber.contexts, sym)
            return nothing
        end
        registration = NewBufferCallbackRegistration(grabber, callback, context)
        callback_pointer = _newbuffer_callback_pointer(registration)
        grabber.contexts[sym] = (registration, callback_pointer)
        delete!(grabber.callback_failures, sym)
        try
            _check(
                _egcall(
                    Val(:setNewBufferEventCallbackF_NBECallbackvp),
                    grabber.handle,
                    callback_pointer,
                    pointer_from_objref(registration),
                ),
                "setNewBufferEventCallback",
            )
        catch
            delete!(grabber.contexts, sym)
            rethrow()
        end
        return nothing
    end
    if sym === :DataStreamData
        if callback === nothing
            _check(
                _egcall(
                    Val(:setDataStreamEventCallbackF_DSECallbackvp),
                    grabber.handle,
                    C_NULL,
                    C_NULL,
                ),
                "setDataStreamEventCallback",
            )
            delete!(grabber.contexts, sym)
            return nothing
        end
        registration = DataStreamCallbackRegistration(grabber, callback, context)
        callback_pointer = _datastream_callback_pointer(registration)
        grabber.contexts[sym] = (registration, callback_pointer)
        delete!(grabber.callback_failures, sym)
        try
            _check(
                _egcall(
                    Val(:setDataStreamEventCallbackF_DSECallbackvp),
                    grabber.handle,
                    callback_pointer,
                    pointer_from_objref(registration),
                ),
                "setDataStreamEventCallback",
            )
        catch
            delete!(grabber.contexts, sym)
            rethrow()
        end
        return nothing
    end
    ctx_ptr = callback === nothing ? C_NULL : pointer_from_objref(grabber)
    cb_ptr = callback === nothing ? C_NULL : _EVENT_CALLBACK_PTRS[sym]
    if callback === nothing
        delete!(grabber.contexts, sym)
    else
        grabber.contexts[sym] = (callback, context)
    end
    if sym === :IoToolboxData
        _check(_egcall(Val(:setIoToolboxEventCallbackF_ITECallbackvp), grabber.handle, cb_ptr, ctx_ptr), "setIoToolboxEventCallback")
    elseif sym === :CicData
        _check(_egcall(Val(:setCicEventCallbackF_CECallbackvp), grabber.handle, cb_ptr, ctx_ptr), "setCicEventCallback")
    elseif sym === :CxpInterfaceData
        _check(_egcall(Val(:setCxpInterfaceEventCallbackF_CIECallbackvp), grabber.handle, cb_ptr, ctx_ptr), "setCxpInterfaceEventCallback")
    elseif sym === :DeviceErrorData
        _check(_egcall(Val(:setDeviceErrorEventCallbackF_DEECallbackvp), grabber.handle, cb_ptr, ctx_ptr), "setDeviceErrorEventCallback")
    elseif sym === :CxpDeviceData
        _check(_egcall(Val(:setCxpDeviceEventCallbackF_CDECallbackvp), grabber.handle, cb_ptr, ctx_ptr), "setCxpDeviceEventCallback")
    elseif sym === :RemoteDeviceData
        _check(_egcall(Val(:setRemoteDeviceEventCallbackF_RDECallbackvp), grabber.handle, cb_ptr, ctx_ptr), "setRemoteDeviceEventCallback")
    else
        throw(ArgumentError("unknown event $(sym)"))
    end
    return nothing
end

function enable_event(grabber::EGrabber, event::Union{Symbol,AbstractString,DataType}=:All)
    sym = _event_symbol(event)
    if sym === :All
        _check(_egcall(Val(:enableEventWAll), grabber.handle), "enableEventAll")
    elseif sym === :NewBufferData
        _check(_egcall(Val(:enableEventWNewBufferData), grabber.handle), "enableEventNewBufferData")
    elseif sym === :IoToolboxData
        _check(_egcall(Val(:enableEventWIoToolboxData), grabber.handle), "enableEventIoToolboxData")
    elseif sym === :CicData
        _check(_egcall(Val(:enableEventWCicData), grabber.handle), "enableEventCicData")
    elseif sym === :DataStreamData
        _check(_egcall(Val(:enableEventWDataStreamData), grabber.handle), "enableEventDataStreamData")
    elseif sym === :CxpInterfaceData
        _check(_egcall(Val(:enableEventWCxpInterfaceData), grabber.handle), "enableEventCxpInterfaceData")
    elseif sym === :DeviceErrorData
        _check(_egcall(Val(:enableEventWDeviceErrorData), grabber.handle), "enableEventDeviceErrorData")
    elseif sym === :CxpDeviceData
        _check(_egcall(Val(:enableEventWCxpDeviceData), grabber.handle), "enableEventCxpDeviceData")
    elseif sym === :RemoteDeviceData
        _check(_egcall(Val(:enableEventWRemoteDeviceData), grabber.handle), "enableEventRemoteDeviceData")
    else
        throw(ArgumentError("unknown event $(sym)"))
    end
    return nothing
end

function disable_event(grabber::EGrabber, event::Union{Symbol,AbstractString,DataType}=:All)
    sym = _event_symbol(event)
    if sym === :All
        _check(_egcall(Val(:disableEventWAll), grabber.handle), "disableEventAll")
    elseif sym === :NewBufferData
        _check(_egcall(Val(:disableEventWNewBufferData), grabber.handle), "disableEventNewBufferData")
    elseif sym === :IoToolboxData
        _check(_egcall(Val(:disableEventWIoToolboxData), grabber.handle), "disableEventIoToolboxData")
    elseif sym === :CicData
        _check(_egcall(Val(:disableEventWCicData), grabber.handle), "disableEventCicData")
    elseif sym === :DataStreamData
        _check(_egcall(Val(:disableEventWDataStreamData), grabber.handle), "disableEventDataStreamData")
    elseif sym === :CxpInterfaceData
        _check(_egcall(Val(:disableEventWCxpInterfaceData), grabber.handle), "disableEventCxpInterfaceData")
    elseif sym === :DeviceErrorData
        _check(_egcall(Val(:disableEventWDeviceErrorData), grabber.handle), "disableEventDeviceErrorData")
    elseif sym === :CxpDeviceData
        _check(_egcall(Val(:disableEventWCxpDeviceData), grabber.handle), "disableEventCxpDeviceData")
    elseif sym === :RemoteDeviceData
        _check(_egcall(Val(:disableEventWRemoteDeviceData), grabber.handle), "disableEventRemoteDeviceData")
    else
        throw(ArgumentError("unknown event $(sym)"))
    end
    return nothing
end

function flush_event(grabber::EGrabber, event::Union{Symbol,AbstractString,DataType}=:All)
    sym = _event_symbol(event)
    if sym === :All
        _check(_egcall(Val(:flushEventWAll), grabber.handle), "flushEventAll")
    elseif sym === :NewBufferData
        _check(_egcall(Val(:flushEventWNewBufferData), grabber.handle), "flushEventNewBufferData")
    elseif sym === :IoToolboxData
        _check(_egcall(Val(:flushEventWIoToolboxData), grabber.handle), "flushEventIoToolboxData")
    elseif sym === :CicData
        _check(_egcall(Val(:flushEventWCicData), grabber.handle), "flushEventCicData")
    elseif sym === :DataStreamData
        _check(_egcall(Val(:flushEventWDataStreamData), grabber.handle), "flushEventDataStreamData")
    elseif sym === :CxpInterfaceData
        _check(_egcall(Val(:flushEventWCxpInterfaceData), grabber.handle), "flushEventCxpInterfaceData")
    elseif sym === :DeviceErrorData
        _check(_egcall(Val(:flushEventWDeviceErrorData), grabber.handle), "flushEventDeviceErrorData")
    elseif sym === :CxpDeviceData
        _check(_egcall(Val(:flushEventWCxpDeviceData), grabber.handle), "flushEventCxpDeviceData")
    elseif sym === :RemoteDeviceData
        _check(_egcall(Val(:flushEventWRemoteDeviceData), grabber.handle), "flushEventRemoteDeviceData")
    else
        throw(ArgumentError("unknown event $(sym)"))
    end
    return nothing
end

function _event_list(events::Vector)
    return events
end

function _event_list(events)
    return [events]
end

function process_event(grabber::EGrabber; events::Union{Symbol,AbstractString,DataType,Vector{Any}}=:Any, timeout::UInt64=LibEGrabber.GENTL_INFINITE)
    list = _event_list(events)
    if any(ev -> _event_symbol(ev) == :Any, list)
        pending = Ref{Csize_t}()
        _check(_egcall(Val(:processEventWAnyFu64), grabber.handle, timeout, pending), "processEventAny")
        _raise_callback_failure(grabber)
        return Int(pending[])
    end
    filter = _events_to_filter(list)
    pending = Ref{Csize_t}()
    _check(_egcall(Val(:processEventFilterFsu64), grabber.handle, filter, timeout, pending), "processEventFilter")
    _raise_callback_failure(grabber)
    return Int(pending[])
end

"""
    try_process_event(grabber)

Process one pending callback without waiting and return whether work was done.
Return `false` immediately when no event is pending.
This method avoids the temporary event-list allocation used by the general
`process_event` selector path and is intended for a bounded on-demand polling
loop. Registered callback bodies still determine whether the complete duty
cycle allocates.
"""
function try_process_event(grabber::EGrabber{CallbackOnDemand})
    pending = Ref{Csize_t}()
    _check(
        _egcall(Val(:getPendingEventCountWAny), grabber.handle, pending),
        "pendingEventCountAny",
    )
    pending[] == 0 && return false
    _check(
        _egcall(Val(:processEventWAnyFu64), grabber.handle, UInt64(0), pending),
        "processEventAny",
    )
    _raise_callback_failure(grabber)
    return true
end

function cancel_event(grabber::EGrabber; events::Union{Symbol,AbstractString,DataType,Vector{Any}}=:Any)
    list = _event_list(events)
    if any(ev -> _event_symbol(ev) == :Any, list)
        _check(_egcall(Val(:cancelEventWAny), grabber.handle), "cancelEventAny")
        return nothing
    end
    filter = _events_to_filter(list)
    _check(_egcall(Val(:cancelEventFilterFs), grabber.handle, filter), "cancelEventFilter")
    return nothing
end

function get_pending_event_count(grabber::EGrabber; events::Union{Symbol,AbstractString,DataType,Vector{Any}}=:Any)
    list = _event_list(events)
    if any(ev -> _event_symbol(ev) == :Any, list)
        count = Ref{Csize_t}()
        _check(_egcall(Val(:getPendingEventCountWAny), grabber.handle, count), "pendingEventCountAny")
        return Int(count[])
    end
    filter = _events_to_filter(list)
    count = Ref{Csize_t}()
    _check(_egcall(Val(:getPendingEventCountFilterFs), grabber.handle, filter, count), "pendingEventCountFilter")
    return Int(count[])
end

function _raise_callback_failure(grabber::EGrabber)
    tid = Threads.threadid()
    if haskey(grabber.callback_failures, tid) && grabber.callback_failures[tid] !== nothing
        err = grabber.callback_failures[tid]
        grabber.callback_failures[tid] = nothing
        throw(err)
    end
    return nothing
end

"Rethrow and clear an exception captured by an SDK-owned event callback."
function check_callback_error(grabber::EGrabber, event=NewBufferData)
    sym = _event_symbol(event)
    error = lock(grabber.callback_lock) do
        failure = get(grabber.callback_failures, sym, nothing)
        failure === nothing || delete!(grabber.callback_failures, sym)
        return failure
    end
    error === nothing && return nothing
    throw(error)
end

function pop_one_of(grabber::EGrabber; events::Union{Symbol,AbstractString,DataType,Vector{Any}}=:Any, timeout::UInt64=LibEGrabber.GENTL_INFINITE)
    list = _event_list(events)
    if any(ev -> _event_symbol(ev) == :Any, list)
        list = _EVENT_ORDER
    end
    filter = _events_to_filter(collect(list))
    oneof = Ref{LibEGrabber.Eur_OneOfAll}()
    _check(LibEGrabber.euEurOOA_create(oneof), "OneOfAll.create")
    try
        position = Ref{Cint}()
        pending = Ref{Csize_t}()
        _check(_egcall(Val(:popEventFilterFsu64EurOOAi_p), grabber.handle, filter, timeout, oneof[], position, pending), "popEventFilter")
        pos = Int(position[])
        event = _EVENT_ORDER[pos]
        if event === :NewBufferData
            data = Ref{LibEGrabber.Eur_NewBufferData}()
            _check(LibEGrabber.euEurOOA_at_position_1(oneof[], data), "OneOfAll.at1")
            return (_wrap_event_data(event, data[]), Int(pending[]))
        elseif event === :IoToolboxData
            data = Ref{LibEGrabber.Eur_IoToolboxData}()
            _check(LibEGrabber.euEurOOA_at_position_2(oneof[], data), "OneOfAll.at2")
            return (_wrap_event_data(event, data[]), Int(pending[]))
        elseif event === :CicData
            data = Ref{LibEGrabber.Eur_CicData}()
            _check(LibEGrabber.euEurOOA_at_position_3(oneof[], data), "OneOfAll.at3")
            return (_wrap_event_data(event, data[]), Int(pending[]))
        elseif event === :DataStreamData
            data = Ref{LibEGrabber.Eur_DataStreamData}()
            _check(LibEGrabber.euEurOOA_at_position_4(oneof[], data), "OneOfAll.at4")
            return (_wrap_event_data(event, data[]), Int(pending[]))
        elseif event === :CxpInterfaceData
            data = Ref{LibEGrabber.Eur_CxpInterfaceData}()
            _check(LibEGrabber.euEurOOA_at_position_5(oneof[], data), "OneOfAll.at5")
            return (_wrap_event_data(event, data[]), Int(pending[]))
        elseif event === :DeviceErrorData
            data = Ref{LibEGrabber.Eur_DeviceErrorData}()
            _check(LibEGrabber.euEurOOA_at_position_6(oneof[], data), "OneOfAll.at6")
            return (_wrap_event_data(event, data[]), Int(pending[]))
        elseif event === :CxpDeviceData
            data = Ref{LibEGrabber.Eur_CxpDeviceData}()
            _check(LibEGrabber.euEurOOA_at_position_7(oneof[], data), "OneOfAll.at7")
            return (_wrap_event_data(event, data[]), Int(pending[]))
        elseif event === :RemoteDeviceData
            data = Ref{LibEGrabber.Eur_RemoteDeviceData}()
            _check(LibEGrabber.euEurOOA_at_position_8(oneof[], data), "OneOfAll.at8")
            return (_wrap_event_data(event, data[]), Int(pending[]))
        end
        throw(ArgumentError("unknown event position $(pos)"))
    finally
        LibEGrabber.euEurOOA_destroy(oneof[])
    end
end
