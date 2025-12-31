export Coaxlink, Grablink, Gigelink, Playlink
export EGrabberCameraInfo, EGrabberDiscovery, EGrabberInfo, EGrabber, EGrabberGenICam
export SystemModule, InterfaceModule, DeviceModule, StreamModule, RemoteModule
export BufferIndexRange, NewBufferData, Buffer, BufferInfo, BufferInfoView, ConvertedBuffer
export GenTLMemory, UserMemory, BusMemory, NvidiaRdmaMemory, UserMemoryArray
export IoToolboxData, CicData, DataStreamData, CxpInterfaceData, DeviceErrorData, CxpDeviceData, RemoteDeviceData
export pop!, pop, cancel_pop, grab!, push!, realloc_buffers, start!, stop!
export buffer_info, buffer_info!, buffer_ptr, buffer_size, buffer_pixel_format, get_pixels, save_to_disk, convert
export announce_and_queue, flush_buffers, reset_buffer_queue, queue, revoke
export get_width, get_height, get_payload_size, get_pixel_format
export get_info, gc_read_port, gc_write_port, gc_read_port_value, gc_write_port_value, gc_read_port_string
export attach_event, invalidate
export attributes, features, features_of, categories, categories_of, enum_entries
export available, readable, writeable, implemented, command, done
export interfaces, source, xml, info, declared
export declare_integer, declare_float, declare_string, undeclare
export run_script, interrupt_script, memento, memento_wave_up, memento_wave_down, memento_wave_reset, memento_wave_value, memento_wave_no_value
export should_reannounce_buffers, should_realloc_buffers
export register_callback, enable_event, disable_event, flush_event, process_event, cancel_event, get_pending_event_count, pop_one_of

import Base: convert

abstract type AbstractModule end
abstract type AbstractGrabber end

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

function Base.getindex(list::EGrabberInfoList, ix::Integer)
    out = Ref{LibEGrabber.Eur_EGrabberInfo}()
    _check(LibEGrabber.euEurEGDiscovery_egrabbersFi(list.discovery.handle, Cint(ix - 1), out), "discovery.egrabbers")
    return _wrap_info(out[])
end

struct EGrabberCameraInfoList
    discovery::EGrabberDiscovery
end

Base.length(list::EGrabberCameraInfoList) = discovery_counts(list.discovery).cameras

function Base.getindex(list::EGrabberCameraInfoList, ix::Integer)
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

"""Information about a discovered camera."""
mutable struct EGrabberCameraInfo
    handle::LibEGrabber.Eur_EGrabberCameraInfo
    gentl::EGenTL
end

function _create_camera_info(handle::LibEGrabber.Eur_EGrabberCameraInfo, gentl::EGenTL)
    obj = EGrabberCameraInfo(handle, gentl)
    finalizer(obj) do o
        LibEGrabber.euEurEGCameraInfo_destroy(o.handle)
    end
    return obj
end

function EGrabberCameraInfo(discovery::EGrabberDiscovery, index::Integer; stream_index::Integer=1)
    out = Ref{LibEGrabber.Eur_EGrabberCameraInfo}()
    _check(LibEGrabber.euEurEGDiscovery_camerasFii(discovery.handle, Cint(index - 1), Cint(stream_index - 1), out), "discovery.cameras")
    return _create_camera_info(out[], discovery.gentl)
end

function EGrabberCameraInfo(discovery::EGrabberDiscovery, user_id::AbstractString; stream_index::Integer=1)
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

function Base.getindex(list::CameraGrabberList, ix::Integer)
    out = Ref{LibEGrabber.Eur_EGrabberInfo}()
    _check(LibEGrabber.euEurEGCameraInfo_grabber_atFs(list.camera.handle, Csize_t(ix - 1), out), "camera.grabber_at")
    return _wrap_info(out[])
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

"""EGrabberInfo property accessors mirroring the Python API."""
function Base.getproperty(info::EGrabberInfo, name::Symbol)
    if name === :interface_index
        return _get_info_int(info, LibEGrabber.euEurEGInfo_get_interfaceIndex, "info.interfaceIndex")
    elseif name === :device_index
        return _get_info_int(info, LibEGrabber.euEurEGInfo_get_deviceIndex, "info.deviceIndex")
    elseif name === :stream_index
        return _get_info_int(info, LibEGrabber.euEurEGInfo_get_streamIndex, "info.streamIndex")
    elseif name === :interfaceID
        return _get_info_string(info, LibEGrabber.euEurEGInfo_get_interfaceID, "info.interfaceID")
    elseif name === :deviceID
        return _get_info_string(info, LibEGrabber.euEurEGInfo_get_deviceID, "info.deviceID")
    elseif name === :streamID
        return _get_info_string(info, LibEGrabber.euEurEGInfo_get_streamID, "info.streamID")
    elseif name === :deviceVendorName
        return _get_info_string(info, LibEGrabber.euEurEGInfo_get_deviceVendorName, "info.deviceVendorName")
    elseif name === :deviceModelName
        return _get_info_string(info, LibEGrabber.euEurEGInfo_get_deviceModelName, "info.deviceModelName")
    elseif name === :deviceDescription
        return _get_info_string(info, LibEGrabber.euEurEGInfo_get_deviceDescription, "info.deviceDescription")
    elseif name === :streamDescription
        return _get_info_string(info, LibEGrabber.euEurEGInfo_get_streamDescription, "info.streamDescription")
    elseif name === :deviceUserID
        return _get_info_string(info, LibEGrabber.euEurEGInfo_get_deviceUserID, "info.deviceUserID")
    elseif name === :deviceSerialNumber
        return _get_info_string(info, LibEGrabber.euEurEGInfo_get_deviceSerialNumber, "info.deviceSerialNumber")
    elseif name === :deviceLicenseStatus
        return _get_info_string(info, LibEGrabber.euEurEGInfo_get_deviceLicenseStatus, "info.deviceLicenseStatus")
    elseif name === :tlType
        return _get_info_string(info, LibEGrabber.euEurEGInfo_get_tlType, "info.tlType")
    elseif name === :firmwareStatus
        return _get_info_string(info, LibEGrabber.euEurEGInfo_get_firmwareStatus, "info.firmwareStatus")
    elseif name === :fanStatus
        return _get_info_string(info, LibEGrabber.euEurEGInfo_get_fanStatus, "info.fanStatus")
    elseif name === :licenseStatus
        return _get_info_string(info, LibEGrabber.euEurEGInfo_get_licenseStatus, "info.licenseStatus")
    elseif name === :isRemoteAvailable
        return _get_info_bool(info, LibEGrabber.euEurEGInfo_get_isRemoteAvailable, "info.isRemoteAvailable")
    elseif name === :isDeviceReadOnly
        return _get_info_bool(info, LibEGrabber.euEurEGInfo_get_isDeviceReadOnly, "info.isDeviceReadOnly")
    end
    return getfield(info, name)
end

struct SystemModule <: AbstractModule
    grabber::AbstractGrabber
end

struct InterfaceModule <: AbstractModule
    grabber::AbstractGrabber
end

struct DeviceModule <: AbstractModule
    grabber::AbstractGrabber
end

struct StreamModule <: AbstractModule
    grabber::AbstractGrabber
end

struct RemoteModule <: AbstractModule
    grabber::AbstractGrabber
end

@inline function _get_string(::SystemModule, grabber, feature)
    return _with_std_string() do str
        _check(LibEGrabber.euEGCOD_getStringOSystemModuleFccp(grabber.handle, feature, str), "system.get")
        _std_string_to_julia(str)
    end
end

@inline function _get_string(::InterfaceModule, grabber, feature)
    return _with_std_string() do str
        _check(LibEGrabber.euEGCOD_getStringOInterfaceModuleFccp(grabber.handle, feature, str), "interface.get")
        _std_string_to_julia(str)
    end
end

@inline function _get_string(::DeviceModule, grabber, feature)
    return _with_std_string() do str
        _check(LibEGrabber.euEGCOD_getStringODeviceModuleFccp(grabber.handle, feature, str), "device.get")
        _std_string_to_julia(str)
    end
end

@inline function _get_string(::StreamModule, grabber, feature)
    return _with_std_string() do str
        _check(LibEGrabber.euEGCOD_getStringOStreamModuleFccp(grabber.handle, feature, str), "stream.get")
        _std_string_to_julia(str)
    end
end

@inline function _get_string(::RemoteModule, grabber, feature)
    return _with_std_string() do str
        _check(LibEGrabber.euEGCOD_getStringORemoteModuleFccp(grabber.handle, feature, str), "remote.get")
        _std_string_to_julia(str)
    end
end

@inline function _get_integer(::SystemModule, grabber, feature, out)
    _check(LibEGrabber.euEGCOD_getIntegerOSystemModuleFccp(grabber.handle, feature, out), "system.getInteger")
end

@inline function _get_integer(::InterfaceModule, grabber, feature, out)
    _check(LibEGrabber.euEGCOD_getIntegerOInterfaceModuleFccp(grabber.handle, feature, out), "interface.getInteger")
end

@inline function _get_integer(::DeviceModule, grabber, feature, out)
    _check(LibEGrabber.euEGCOD_getIntegerODeviceModuleFccp(grabber.handle, feature, out), "device.getInteger")
end

@inline function _get_integer(::StreamModule, grabber, feature, out)
    _check(LibEGrabber.euEGCOD_getIntegerOStreamModuleFccp(grabber.handle, feature, out), "stream.getInteger")
end

@inline function _get_integer(::RemoteModule, grabber, feature, out)
    _check(LibEGrabber.euEGCOD_getIntegerORemoteModuleFccp(grabber.handle, feature, out), "remote.getInteger")
end

@inline function _get_float(::SystemModule, grabber, feature, out)
    _check(LibEGrabber.euEGCOD_getFloatOSystemModuleFccp(grabber.handle, feature, out), "system.getFloat")
end

@inline function _get_float(::InterfaceModule, grabber, feature, out)
    _check(LibEGrabber.euEGCOD_getFloatOInterfaceModuleFccp(grabber.handle, feature, out), "interface.getFloat")
end

@inline function _get_float(::DeviceModule, grabber, feature, out)
    _check(LibEGrabber.euEGCOD_getFloatODeviceModuleFccp(grabber.handle, feature, out), "device.getFloat")
end

@inline function _get_float(::StreamModule, grabber, feature, out)
    _check(LibEGrabber.euEGCOD_getFloatOStreamModuleFccp(grabber.handle, feature, out), "stream.getFloat")
end

@inline function _get_float(::RemoteModule, grabber, feature, out)
    _check(LibEGrabber.euEGCOD_getFloatORemoteModuleFccp(grabber.handle, feature, out), "remote.getFloat")
end

@inline function _set_string(::SystemModule, grabber, feature, value)
    _check(LibEGrabber.euEGCOD_setStringOSystemModuleFccpccp(grabber.handle, feature, value), "system.set")
end

@inline function _set_string(::InterfaceModule, grabber, feature, value)
    _check(LibEGrabber.euEGCOD_setStringOInterfaceModuleFccpccp(grabber.handle, feature, value), "interface.set")
end

@inline function _set_string(::DeviceModule, grabber, feature, value)
    _check(LibEGrabber.euEGCOD_setStringODeviceModuleFccpccp(grabber.handle, feature, value), "device.set")
end

@inline function _set_string(::StreamModule, grabber, feature, value)
    _check(LibEGrabber.euEGCOD_setStringOStreamModuleFccpccp(grabber.handle, feature, value), "stream.set")
end

@inline function _set_string(::RemoteModule, grabber, feature, value)
    _check(LibEGrabber.euEGCOD_setStringORemoteModuleFccpccp(grabber.handle, feature, value), "remote.set")
end

@inline function _set_integer(::SystemModule, grabber, feature, value)
    _check(LibEGrabber.euEGCOD_setIntegerOSystemModuleFccpi64(grabber.handle, feature, Int64(value)), "system.setInteger")
end

@inline function _set_integer(::InterfaceModule, grabber, feature, value)
    _check(LibEGrabber.euEGCOD_setIntegerOInterfaceModuleFccpi64(grabber.handle, feature, Int64(value)), "interface.setInteger")
end

@inline function _set_integer(::DeviceModule, grabber, feature, value)
    _check(LibEGrabber.euEGCOD_setIntegerODeviceModuleFccpi64(grabber.handle, feature, Int64(value)), "device.setInteger")
end

@inline function _set_integer(::StreamModule, grabber, feature, value)
    _check(LibEGrabber.euEGCOD_setIntegerOStreamModuleFccpi64(grabber.handle, feature, Int64(value)), "stream.setInteger")
end

@inline function _set_integer(::RemoteModule, grabber, feature, value)
    _check(LibEGrabber.euEGCOD_setIntegerORemoteModuleFccpi64(grabber.handle, feature, Int64(value)), "remote.setInteger")
end

@inline function _set_float(::SystemModule, grabber, feature, value)
    _check(LibEGrabber.euEGCOD_setFloatOSystemModuleFccpd(grabber.handle, feature, Cdouble(value)), "system.setFloat")
end

@inline function _set_float(::InterfaceModule, grabber, feature, value)
    _check(LibEGrabber.euEGCOD_setFloatOInterfaceModuleFccpd(grabber.handle, feature, Cdouble(value)), "interface.setFloat")
end

@inline function _set_float(::DeviceModule, grabber, feature, value)
    _check(LibEGrabber.euEGCOD_setFloatODeviceModuleFccpd(grabber.handle, feature, Cdouble(value)), "device.setFloat")
end

@inline function _set_float(::StreamModule, grabber, feature, value)
    _check(LibEGrabber.euEGCOD_setFloatOStreamModuleFccpd(grabber.handle, feature, Cdouble(value)), "stream.setFloat")
end

@inline function _set_float(::RemoteModule, grabber, feature, value)
    _check(LibEGrabber.euEGCOD_setFloatORemoteModuleFccpd(grabber.handle, feature, Cdouble(value)), "remote.setFloat")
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
        if mod isa SystemModule
            _check(LibEGrabber.euEGCOD_getStringListOSystemModuleFccp(mod.grabber.handle, feature, vec), "system.getStringList")
        elseif mod isa InterfaceModule
            _check(LibEGrabber.euEGCOD_getStringListOInterfaceModuleFccp(mod.grabber.handle, feature, vec), "interface.getStringList")
        elseif mod isa DeviceModule
            _check(LibEGrabber.euEGCOD_getStringListODeviceModuleFccp(mod.grabber.handle, feature, vec), "device.getStringList")
        elseif mod isa StreamModule
            _check(LibEGrabber.euEGCOD_getStringListOStreamModuleFccp(mod.grabber.handle, feature, vec), "stream.getStringList")
        elseif mod isa RemoteModule
            _check(LibEGrabber.euEGCOD_getStringListORemoteModuleFccp(mod.grabber.handle, feature, vec), "remote.getStringList")
        end
        _vector_std_string_to_julia(vec)
    end
end

function get(mod::AbstractModule, feature::AbstractString, ::Type{Vector{UInt8}})
    size = get(mod, feature * ".Length", Int64)
    data = Vector{UInt8}(undef, Int(size))
    if mod isa SystemModule
        _check(LibEGrabber.euEGCOD_getRegisterOSystemModuleFccpvps(mod.grabber.handle, feature, pointer(data), Csize_t(length(data))), "system.getRegister")
    elseif mod isa InterfaceModule
        _check(LibEGrabber.euEGCOD_getRegisterOInterfaceModuleFccpvps(mod.grabber.handle, feature, pointer(data), Csize_t(length(data))), "interface.getRegister")
    elseif mod isa DeviceModule
        _check(LibEGrabber.euEGCOD_getRegisterODeviceModuleFccpvps(mod.grabber.handle, feature, pointer(data), Csize_t(length(data))), "device.getRegister")
    elseif mod isa StreamModule
        _check(LibEGrabber.euEGCOD_getRegisterOStreamModuleFccpvps(mod.grabber.handle, feature, pointer(data), Csize_t(length(data))), "stream.getRegister")
    elseif mod isa RemoteModule
        _check(LibEGrabber.euEGCOD_getRegisterORemoteModuleFccpvps(mod.grabber.handle, feature, pointer(data), Csize_t(length(data))), "remote.getRegister")
    end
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
    if mod isa SystemModule
        _check(LibEGrabber.euEGCOD_setRegisterOSystemModuleFccpvps(mod.grabber.handle, feature, pointer(value), Csize_t(length(value))), "system.setRegister")
    elseif mod isa InterfaceModule
        _check(LibEGrabber.euEGCOD_setRegisterOInterfaceModuleFccpvps(mod.grabber.handle, feature, pointer(value), Csize_t(length(value))), "interface.setRegister")
    elseif mod isa DeviceModule
        _check(LibEGrabber.euEGCOD_setRegisterODeviceModuleFccpvps(mod.grabber.handle, feature, pointer(value), Csize_t(length(value))), "device.setRegister")
    elseif mod isa StreamModule
        _check(LibEGrabber.euEGCOD_setRegisterOStreamModuleFccpvps(mod.grabber.handle, feature, pointer(value), Csize_t(length(value))), "stream.setRegister")
    elseif mod isa RemoteModule
        _check(LibEGrabber.euEGCOD_setRegisterORemoteModuleFccpvps(mod.grabber.handle, feature, pointer(value), Csize_t(length(value))), "remote.setRegister")
    end
    return nothing
end

function execute(mod::AbstractModule, feature::AbstractString)
    if mod isa SystemModule
        _check(LibEGrabber.euEGCOD_executeOSystemModuleFccp(mod.grabber.handle, feature), "system.execute")
    elseif mod isa InterfaceModule
        _check(LibEGrabber.euEGCOD_executeOInterfaceModuleFccp(mod.grabber.handle, feature), "interface.execute")
    elseif mod isa DeviceModule
        _check(LibEGrabber.euEGCOD_executeODeviceModuleFccp(mod.grabber.handle, feature), "device.execute")
    elseif mod isa StreamModule
        _check(LibEGrabber.euEGCOD_executeOStreamModuleFccp(mod.grabber.handle, feature), "stream.execute")
    elseif mod isa RemoteModule
        _check(LibEGrabber.euEGCOD_executeORemoteModuleFccp(mod.grabber.handle, feature), "remote.execute")
    end
    return nothing
end

function attach_event(mod::AbstractModule, event_id::Integer, event_data::Union{Nothing,AbstractVector{UInt8}}=nothing)
    buffer = event_data === nothing ? C_NULL : pointer(event_data)
    size = event_data === nothing ? 0 : length(event_data)
    if mod isa SystemModule
        _check(LibEGrabber.euEGCOD_attachEventOSystemModuleFu64vps(mod.grabber.handle, UInt64(event_id), buffer, Csize_t(size)), "system.attachEvent")
    elseif mod isa InterfaceModule
        _check(LibEGrabber.euEGCOD_attachEventOInterfaceModuleFu64vps(mod.grabber.handle, UInt64(event_id), buffer, Csize_t(size)), "interface.attachEvent")
    elseif mod isa DeviceModule
        _check(LibEGrabber.euEGCOD_attachEventODeviceModuleFu64vps(mod.grabber.handle, UInt64(event_id), buffer, Csize_t(size)), "device.attachEvent")
    elseif mod isa StreamModule
        _check(LibEGrabber.euEGCOD_attachEventOStreamModuleFu64vps(mod.grabber.handle, UInt64(event_id), buffer, Csize_t(size)), "stream.attachEvent")
    elseif mod isa RemoteModule
        _check(LibEGrabber.euEGCOD_attachEventORemoteModuleFu64vps(mod.grabber.handle, UInt64(event_id), buffer, Csize_t(size)), "remote.attachEvent")
    end
    return nothing
end

function invalidate(mod::AbstractModule, feature::AbstractString)
    if mod isa SystemModule
        _check(LibEGrabber.euEGCOD_invalidateOSystemModuleFccp(mod.grabber.handle, feature), "system.invalidate")
    elseif mod isa InterfaceModule
        _check(LibEGrabber.euEGCOD_invalidateOInterfaceModuleFccp(mod.grabber.handle, feature), "interface.invalidate")
    elseif mod isa DeviceModule
        _check(LibEGrabber.euEGCOD_invalidateODeviceModuleFccp(mod.grabber.handle, feature), "device.invalidate")
    elseif mod isa StreamModule
        _check(LibEGrabber.euEGCOD_invalidateOStreamModuleFccp(mod.grabber.handle, feature), "stream.invalidate")
    elseif mod isa RemoteModule
        _check(LibEGrabber.euEGCOD_invalidateORemoteModuleFccp(mod.grabber.handle, feature), "remote.invalidate")
    end
    return nothing
end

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

function get_info(mod::AbstractModule, cmd::Integer, info_datatype::Union{Nothing,Integer}=nothing)
    if mod isa RemoteModule
        throw(ArgumentError("get_info is not supported for RemoteModule"))
    end
    if info_datatype === nothing
        box = Ref{LibEGrabber.Eur_InfoCommandInfo}()
        if mod isa SystemModule
            _check(LibEGrabber.euEGCOD_getInfoA_CINFOOSystemModuleFi32(mod.grabber.handle, Cint(cmd), box), "system.getInfo")
        elseif mod isa InterfaceModule
            _check(LibEGrabber.euEGCOD_getInfoA_CINFOOInterfaceModuleFi32(mod.grabber.handle, Cint(cmd), box), "interface.getInfo")
        elseif mod isa DeviceModule
            _check(LibEGrabber.euEGCOD_getInfoA_CINFOODeviceModuleFi32(mod.grabber.handle, Cint(cmd), box), "device.getInfo")
        elseif mod isa StreamModule
            _check(LibEGrabber.euEGCOD_getInfoA_CINFOOStreamModuleFi32(mod.grabber.handle, Cint(cmd), box), "stream.getInfo")
        end
        info_datatype = _info_command_datatype(box[])
        LibEGrabber.euEurCINFO_destroy(box[])
    end
    if info_datatype == LibEGrabber.INFO_DATATYPE_STRING
        return _with_std_string() do str
            if mod isa SystemModule
                _check(LibEGrabber.euEGCOD_getInfoASsOSystemModuleFi32(mod.grabber.handle, Cint(cmd), str), "system.getInfoString")
            elseif mod isa InterfaceModule
                _check(LibEGrabber.euEGCOD_getInfoASsOInterfaceModuleFi32(mod.grabber.handle, Cint(cmd), str), "interface.getInfoString")
            elseif mod isa DeviceModule
                _check(LibEGrabber.euEGCOD_getInfoASsODeviceModuleFi32(mod.grabber.handle, Cint(cmd), str), "device.getInfoString")
            elseif mod isa StreamModule
                _check(LibEGrabber.euEGCOD_getInfoASsOStreamModuleFi32(mod.grabber.handle, Cint(cmd), str), "stream.getInfoString")
            end
            _std_string_to_julia(str)
        end
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_STRINGLIST
        return _with_vector_std_string() do vec
            if mod isa SystemModule
                _check(LibEGrabber.euEGCOD_getInfoASv_std_stringOSystemModuleFi32(mod.grabber.handle, Cint(cmd), vec), "system.getInfoStringList")
            elseif mod isa InterfaceModule
                _check(LibEGrabber.euEGCOD_getInfoASv_std_stringOInterfaceModuleFi32(mod.grabber.handle, Cint(cmd), vec), "interface.getInfoStringList")
            elseif mod isa DeviceModule
                _check(LibEGrabber.euEGCOD_getInfoASv_std_stringODeviceModuleFi32(mod.grabber.handle, Cint(cmd), vec), "device.getInfoStringList")
            elseif mod isa StreamModule
                _check(LibEGrabber.euEGCOD_getInfoASv_std_stringOStreamModuleFi32(mod.grabber.handle, Cint(cmd), vec), "stream.getInfoStringList")
            end
            _vector_std_string_to_julia(vec)
        end
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_BUFFER
        return _with_vector_char() do vec
            if mod isa SystemModule
                _check(LibEGrabber.euEGCOD_getInfoASvcOSystemModuleFi32(mod.grabber.handle, Cint(cmd), vec), "system.getInfoBuffer")
            elseif mod isa InterfaceModule
                _check(LibEGrabber.euEGCOD_getInfoASvcOInterfaceModuleFi32(mod.grabber.handle, Cint(cmd), vec), "interface.getInfoBuffer")
            elseif mod isa DeviceModule
                _check(LibEGrabber.euEGCOD_getInfoASvcODeviceModuleFi32(mod.grabber.handle, Cint(cmd), vec), "device.getInfoBuffer")
            elseif mod isa StreamModule
                _check(LibEGrabber.euEGCOD_getInfoASvcOStreamModuleFi32(mod.grabber.handle, Cint(cmd), vec), "stream.getInfoBuffer")
            end
            _vector_char_to_julia(vec)
        end
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_BOOL8
        out = Ref{LibEGrabber.bool8_t}()
        if mod isa SystemModule
            _check(LibEGrabber.euEGCOD_getInfoAb8OSystemModuleFi32(mod.grabber.handle, Cint(cmd), out), "system.getInfoBool")
        elseif mod isa InterfaceModule
            _check(LibEGrabber.euEGCOD_getInfoAb8OInterfaceModuleFi32(mod.grabber.handle, Cint(cmd), out), "interface.getInfoBool")
        elseif mod isa DeviceModule
            _check(LibEGrabber.euEGCOD_getInfoAb8ODeviceModuleFi32(mod.grabber.handle, Cint(cmd), out), "device.getInfoBool")
        elseif mod isa StreamModule
            _check(LibEGrabber.euEGCOD_getInfoAb8OStreamModuleFi32(mod.grabber.handle, Cint(cmd), out), "stream.getInfoBool")
        end
        return out[] != 0
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_SIZET
        out = Ref{Csize_t}()
        if mod isa SystemModule
            _check(LibEGrabber.euEGCOD_getInfoAsOSystemModuleFi32(mod.grabber.handle, Cint(cmd), out), "system.getInfoSize")
        elseif mod isa InterfaceModule
            _check(LibEGrabber.euEGCOD_getInfoAsOInterfaceModuleFi32(mod.grabber.handle, Cint(cmd), out), "interface.getInfoSize")
        elseif mod isa DeviceModule
            _check(LibEGrabber.euEGCOD_getInfoAsODeviceModuleFi32(mod.grabber.handle, Cint(cmd), out), "device.getInfoSize")
        elseif mod isa StreamModule
            _check(LibEGrabber.euEGCOD_getInfoAsOStreamModuleFi32(mod.grabber.handle, Cint(cmd), out), "stream.getInfoSize")
        end
        return Int(out[])
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_INT16
        out = Ref{Int16}()
        if mod isa SystemModule
            _check(LibEGrabber.euEGCOD_getInfoAi16OSystemModuleFi32(mod.grabber.handle, Cint(cmd), out), "system.getInfoInt16")
        elseif mod isa InterfaceModule
            _check(LibEGrabber.euEGCOD_getInfoAi16OInterfaceModuleFi32(mod.grabber.handle, Cint(cmd), out), "interface.getInfoInt16")
        elseif mod isa DeviceModule
            _check(LibEGrabber.euEGCOD_getInfoAi16ODeviceModuleFi32(mod.grabber.handle, Cint(cmd), out), "device.getInfoInt16")
        elseif mod isa StreamModule
            _check(LibEGrabber.euEGCOD_getInfoAi16OStreamModuleFi32(mod.grabber.handle, Cint(cmd), out), "stream.getInfoInt16")
        end
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_INT8
        out = Ref{Int8}()
        if mod isa SystemModule
            _check(LibEGrabber.euEGCOD_getInfoAi8OSystemModuleFi32(mod.grabber.handle, Cint(cmd), out), "system.getInfoInt8")
        elseif mod isa InterfaceModule
            _check(LibEGrabber.euEGCOD_getInfoAi8OInterfaceModuleFi32(mod.grabber.handle, Cint(cmd), out), "interface.getInfoInt8")
        elseif mod isa DeviceModule
            _check(LibEGrabber.euEGCOD_getInfoAi8ODeviceModuleFi32(mod.grabber.handle, Cint(cmd), out), "device.getInfoInt8")
        elseif mod isa StreamModule
            _check(LibEGrabber.euEGCOD_getInfoAi8OStreamModuleFi32(mod.grabber.handle, Cint(cmd), out), "stream.getInfoInt8")
        end
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_INT32
        out = Ref{Int32}()
        if mod isa SystemModule
            _check(LibEGrabber.euEGCOD_getInfoAi32OSystemModuleFi32(mod.grabber.handle, Cint(cmd), out), "system.getInfoInt32")
        elseif mod isa InterfaceModule
            _check(LibEGrabber.euEGCOD_getInfoAi32OInterfaceModuleFi32(mod.grabber.handle, Cint(cmd), out), "interface.getInfoInt32")
        elseif mod isa DeviceModule
            _check(LibEGrabber.euEGCOD_getInfoAi32ODeviceModuleFi32(mod.grabber.handle, Cint(cmd), out), "device.getInfoInt32")
        elseif mod isa StreamModule
            _check(LibEGrabber.euEGCOD_getInfoAi32OStreamModuleFi32(mod.grabber.handle, Cint(cmd), out), "stream.getInfoInt32")
        end
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_INT64
        out = Ref{Int64}()
        if mod isa SystemModule
            _check(LibEGrabber.euEGCOD_getInfoAi64OSystemModuleFi32(mod.grabber.handle, Cint(cmd), out), "system.getInfoInt64")
        elseif mod isa InterfaceModule
            _check(LibEGrabber.euEGCOD_getInfoAi64OInterfaceModuleFi32(mod.grabber.handle, Cint(cmd), out), "interface.getInfoInt64")
        elseif mod isa DeviceModule
            _check(LibEGrabber.euEGCOD_getInfoAi64ODeviceModuleFi32(mod.grabber.handle, Cint(cmd), out), "device.getInfoInt64")
        elseif mod isa StreamModule
            _check(LibEGrabber.euEGCOD_getInfoAi64OStreamModuleFi32(mod.grabber.handle, Cint(cmd), out), "stream.getInfoInt64")
        end
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_UINT16
        out = Ref{UInt16}()
        if mod isa SystemModule
            _check(LibEGrabber.euEGCOD_getInfoAu16OSystemModuleFi32(mod.grabber.handle, Cint(cmd), out), "system.getInfoUInt16")
        elseif mod isa InterfaceModule
            _check(LibEGrabber.euEGCOD_getInfoAu16OInterfaceModuleFi32(mod.grabber.handle, Cint(cmd), out), "interface.getInfoUInt16")
        elseif mod isa DeviceModule
            _check(LibEGrabber.euEGCOD_getInfoAu16ODeviceModuleFi32(mod.grabber.handle, Cint(cmd), out), "device.getInfoUInt16")
        elseif mod isa StreamModule
            _check(LibEGrabber.euEGCOD_getInfoAu16OStreamModuleFi32(mod.grabber.handle, Cint(cmd), out), "stream.getInfoUInt16")
        end
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_UINT32
        out = Ref{UInt32}()
        if mod isa SystemModule
            _check(LibEGrabber.euEGCOD_getInfoAu32OSystemModuleFi32(mod.grabber.handle, Cint(cmd), out), "system.getInfoUInt32")
        elseif mod isa InterfaceModule
            _check(LibEGrabber.euEGCOD_getInfoAu32OInterfaceModuleFi32(mod.grabber.handle, Cint(cmd), out), "interface.getInfoUInt32")
        elseif mod isa DeviceModule
            _check(LibEGrabber.euEGCOD_getInfoAu32ODeviceModuleFi32(mod.grabber.handle, Cint(cmd), out), "device.getInfoUInt32")
        elseif mod isa StreamModule
            _check(LibEGrabber.euEGCOD_getInfoAu32OStreamModuleFi32(mod.grabber.handle, Cint(cmd), out), "stream.getInfoUInt32")
        end
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_UINT8
        out = Ref{UInt8}()
        if mod isa SystemModule
            _check(LibEGrabber.euEGCOD_getInfoAu8OSystemModuleFi32(mod.grabber.handle, Cint(cmd), out), "system.getInfoUInt8")
        elseif mod isa InterfaceModule
            _check(LibEGrabber.euEGCOD_getInfoAu8OInterfaceModuleFi32(mod.grabber.handle, Cint(cmd), out), "interface.getInfoUInt8")
        elseif mod isa DeviceModule
            _check(LibEGrabber.euEGCOD_getInfoAu8ODeviceModuleFi32(mod.grabber.handle, Cint(cmd), out), "device.getInfoUInt8")
        elseif mod isa StreamModule
            _check(LibEGrabber.euEGCOD_getInfoAu8OStreamModuleFi32(mod.grabber.handle, Cint(cmd), out), "stream.getInfoUInt8")
        end
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_UINT64
        out = Ref{UInt64}()
        if mod isa SystemModule
            _check(LibEGrabber.euEGCOD_getInfoAu64OSystemModuleFi32(mod.grabber.handle, Cint(cmd), out), "system.getInfoUInt64")
        elseif mod isa InterfaceModule
            _check(LibEGrabber.euEGCOD_getInfoAu64OInterfaceModuleFi32(mod.grabber.handle, Cint(cmd), out), "interface.getInfoUInt64")
        elseif mod isa DeviceModule
            _check(LibEGrabber.euEGCOD_getInfoAu64ODeviceModuleFi32(mod.grabber.handle, Cint(cmd), out), "device.getInfoUInt64")
        elseif mod isa StreamModule
            _check(LibEGrabber.euEGCOD_getInfoAu64OStreamModuleFi32(mod.grabber.handle, Cint(cmd), out), "stream.getInfoUInt64")
        end
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_FLOAT64
        out = Ref{Cdouble}()
        if mod isa SystemModule
            _check(LibEGrabber.euEGCOD_getInfoAdOSystemModuleFi32(mod.grabber.handle, Cint(cmd), out), "system.getInfoFloat64")
        elseif mod isa InterfaceModule
            _check(LibEGrabber.euEGCOD_getInfoAdOInterfaceModuleFi32(mod.grabber.handle, Cint(cmd), out), "interface.getInfoFloat64")
        elseif mod isa DeviceModule
            _check(LibEGrabber.euEGCOD_getInfoAdODeviceModuleFi32(mod.grabber.handle, Cint(cmd), out), "device.getInfoFloat64")
        elseif mod isa StreamModule
            _check(LibEGrabber.euEGCOD_getInfoAdOStreamModuleFi32(mod.grabber.handle, Cint(cmd), out), "stream.getInfoFloat64")
        end
        return Float64(out[])
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_PTR
        out = Ref{Ptr{Cvoid}}()
        if mod isa SystemModule
            _check(LibEGrabber.euEGCOD_getInfoAvptrOSystemModuleFi32(mod.grabber.handle, Cint(cmd), out), "system.getInfoPtr")
        elseif mod isa InterfaceModule
            _check(LibEGrabber.euEGCOD_getInfoAvptrOInterfaceModuleFi32(mod.grabber.handle, Cint(cmd), out), "interface.getInfoPtr")
        elseif mod isa DeviceModule
            _check(LibEGrabber.euEGCOD_getInfoAvptrODeviceModuleFi32(mod.grabber.handle, Cint(cmd), out), "device.getInfoPtr")
        elseif mod isa StreamModule
            _check(LibEGrabber.euEGCOD_getInfoAvptrOStreamModuleFi32(mod.grabber.handle, Cint(cmd), out), "stream.getInfoPtr")
        end
        return out[]
    end
    throw(ArgumentError("unsupported info datatype $(info_datatype)"))
end

function gc_read_port(mod::AbstractModule, address::Integer, size::Integer)
    return _with_vector_char() do vec
        if mod isa SystemModule
            _check(LibEGrabber.euEGCOD_gcReadPortOSystemModuleFu64s(mod.grabber.handle, UInt64(address), Csize_t(size), vec), "system.gcReadPort")
        elseif mod isa InterfaceModule
            _check(LibEGrabber.euEGCOD_gcReadPortOInterfaceModuleFu64s(mod.grabber.handle, UInt64(address), Csize_t(size), vec), "interface.gcReadPort")
        elseif mod isa DeviceModule
            _check(LibEGrabber.euEGCOD_gcReadPortODeviceModuleFu64s(mod.grabber.handle, UInt64(address), Csize_t(size), vec), "device.gcReadPort")
        elseif mod isa StreamModule
            _check(LibEGrabber.euEGCOD_gcReadPortOStreamModuleFu64s(mod.grabber.handle, UInt64(address), Csize_t(size), vec), "stream.gcReadPort")
        elseif mod isa RemoteModule
            _check(LibEGrabber.euEGCOD_gcReadPortORemoteModuleFu64s(mod.grabber.handle, UInt64(address), Csize_t(size), vec), "remote.gcReadPort")
        end
        _vector_char_to_julia(vec)
    end
end

function gc_write_port(mod::AbstractModule, address::Integer, data::AbstractVector{UInt8})
    _with_vector_char_from(data) do vec
        if mod isa SystemModule
            _check(LibEGrabber.euEGCOD_gcWritePortOSystemModuleFu64Svc(mod.grabber.handle, UInt64(address), vec), "system.gcWritePort")
        elseif mod isa InterfaceModule
            _check(LibEGrabber.euEGCOD_gcWritePortOInterfaceModuleFu64Svc(mod.grabber.handle, UInt64(address), vec), "interface.gcWritePort")
        elseif mod isa DeviceModule
            _check(LibEGrabber.euEGCOD_gcWritePortODeviceModuleFu64Svc(mod.grabber.handle, UInt64(address), vec), "device.gcWritePort")
        elseif mod isa StreamModule
            _check(LibEGrabber.euEGCOD_gcWritePortOStreamModuleFu64Svc(mod.grabber.handle, UInt64(address), vec), "stream.gcWritePort")
        elseif mod isa RemoteModule
            _check(LibEGrabber.euEGCOD_gcWritePortORemoteModuleFu64Svc(mod.grabber.handle, UInt64(address), vec), "remote.gcWritePort")
        end
    end
    return nothing
end

function gc_read_port_value(mod::AbstractModule, address::Integer, ::Type{Bool})
    out = Ref{LibEGrabber.bool8_t}()
    if mod isa SystemModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAb8OSystemModuleFu64(mod.grabber.handle, UInt64(address), out), "system.gcReadPortValueBool")
    elseif mod isa InterfaceModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAb8OInterfaceModuleFu64(mod.grabber.handle, UInt64(address), out), "interface.gcReadPortValueBool")
    elseif mod isa DeviceModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAb8ODeviceModuleFu64(mod.grabber.handle, UInt64(address), out), "device.gcReadPortValueBool")
    elseif mod isa StreamModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAb8OStreamModuleFu64(mod.grabber.handle, UInt64(address), out), "stream.gcReadPortValueBool")
    elseif mod isa RemoteModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAb8ORemoteModuleFu64(mod.grabber.handle, UInt64(address), out), "remote.gcReadPortValueBool")
    end
    return out[] != 0
end

function gc_read_port_value(mod::AbstractModule, address::Integer, ::Type{Int64})
    out = Ref{Int64}()
    if mod isa SystemModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAi64OSystemModuleFu64(mod.grabber.handle, UInt64(address), out), "system.gcReadPortValueInt64")
    elseif mod isa InterfaceModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAi64OInterfaceModuleFu64(mod.grabber.handle, UInt64(address), out), "interface.gcReadPortValueInt64")
    elseif mod isa DeviceModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAi64ODeviceModuleFu64(mod.grabber.handle, UInt64(address), out), "device.gcReadPortValueInt64")
    elseif mod isa StreamModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAi64OStreamModuleFu64(mod.grabber.handle, UInt64(address), out), "stream.gcReadPortValueInt64")
    elseif mod isa RemoteModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAi64ORemoteModuleFu64(mod.grabber.handle, UInt64(address), out), "remote.gcReadPortValueInt64")
    end
    return out[]
end

function gc_read_port_value(mod::AbstractModule, address::Integer, ::Type{Int32})
    out = Ref{Int32}()
    if mod isa SystemModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAi32OSystemModuleFu64(mod.grabber.handle, UInt64(address), out), "system.gcReadPortValueInt32")
    elseif mod isa InterfaceModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAi32OInterfaceModuleFu64(mod.grabber.handle, UInt64(address), out), "interface.gcReadPortValueInt32")
    elseif mod isa DeviceModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAi32ODeviceModuleFu64(mod.grabber.handle, UInt64(address), out), "device.gcReadPortValueInt32")
    elseif mod isa StreamModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAi32OStreamModuleFu64(mod.grabber.handle, UInt64(address), out), "stream.gcReadPortValueInt32")
    elseif mod isa RemoteModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAi32ORemoteModuleFu64(mod.grabber.handle, UInt64(address), out), "remote.gcReadPortValueInt32")
    end
    return out[]
end

function gc_read_port_value(mod::AbstractModule, address::Integer, ::Type{Int16})
    out = Ref{Int16}()
    if mod isa SystemModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAi16OSystemModuleFu64(mod.grabber.handle, UInt64(address), out), "system.gcReadPortValueInt16")
    elseif mod isa InterfaceModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAi16OInterfaceModuleFu64(mod.grabber.handle, UInt64(address), out), "interface.gcReadPortValueInt16")
    elseif mod isa DeviceModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAi16ODeviceModuleFu64(mod.grabber.handle, UInt64(address), out), "device.gcReadPortValueInt16")
    elseif mod isa StreamModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAi16OStreamModuleFu64(mod.grabber.handle, UInt64(address), out), "stream.gcReadPortValueInt16")
    elseif mod isa RemoteModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAi16ORemoteModuleFu64(mod.grabber.handle, UInt64(address), out), "remote.gcReadPortValueInt16")
    end
    return out[]
end

function gc_read_port_value(mod::AbstractModule, address::Integer, ::Type{Int8})
    out = Ref{Int8}()
    if mod isa SystemModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAi8OSystemModuleFu64(mod.grabber.handle, UInt64(address), out), "system.gcReadPortValueInt8")
    elseif mod isa InterfaceModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAi8OInterfaceModuleFu64(mod.grabber.handle, UInt64(address), out), "interface.gcReadPortValueInt8")
    elseif mod isa DeviceModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAi8ODeviceModuleFu64(mod.grabber.handle, UInt64(address), out), "device.gcReadPortValueInt8")
    elseif mod isa StreamModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAi8OStreamModuleFu64(mod.grabber.handle, UInt64(address), out), "stream.gcReadPortValueInt8")
    elseif mod isa RemoteModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAi8ORemoteModuleFu64(mod.grabber.handle, UInt64(address), out), "remote.gcReadPortValueInt8")
    end
    return out[]
end

function gc_read_port_value(mod::AbstractModule, address::Integer, ::Type{UInt64})
    out = Ref{UInt64}()
    if mod isa SystemModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAu64OSystemModuleFu64(mod.grabber.handle, UInt64(address), out), "system.gcReadPortValueUInt64")
    elseif mod isa InterfaceModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAu64OInterfaceModuleFu64(mod.grabber.handle, UInt64(address), out), "interface.gcReadPortValueUInt64")
    elseif mod isa DeviceModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAu64ODeviceModuleFu64(mod.grabber.handle, UInt64(address), out), "device.gcReadPortValueUInt64")
    elseif mod isa StreamModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAu64OStreamModuleFu64(mod.grabber.handle, UInt64(address), out), "stream.gcReadPortValueUInt64")
    elseif mod isa RemoteModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAu64ORemoteModuleFu64(mod.grabber.handle, UInt64(address), out), "remote.gcReadPortValueUInt64")
    end
    return out[]
end

function gc_read_port_value(mod::AbstractModule, address::Integer, ::Type{UInt32})
    out = Ref{UInt32}()
    if mod isa SystemModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAu32OSystemModuleFu64(mod.grabber.handle, UInt64(address), out), "system.gcReadPortValueUInt32")
    elseif mod isa InterfaceModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAu32OInterfaceModuleFu64(mod.grabber.handle, UInt64(address), out), "interface.gcReadPortValueUInt32")
    elseif mod isa DeviceModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAu32ODeviceModuleFu64(mod.grabber.handle, UInt64(address), out), "device.gcReadPortValueUInt32")
    elseif mod isa StreamModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAu32OStreamModuleFu64(mod.grabber.handle, UInt64(address), out), "stream.gcReadPortValueUInt32")
    elseif mod isa RemoteModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAu32ORemoteModuleFu64(mod.grabber.handle, UInt64(address), out), "remote.gcReadPortValueUInt32")
    end
    return out[]
end

function gc_read_port_value(mod::AbstractModule, address::Integer, ::Type{UInt16})
    out = Ref{UInt16}()
    if mod isa SystemModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAu16OSystemModuleFu64(mod.grabber.handle, UInt64(address), out), "system.gcReadPortValueUInt16")
    elseif mod isa InterfaceModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAu16OInterfaceModuleFu64(mod.grabber.handle, UInt64(address), out), "interface.gcReadPortValueUInt16")
    elseif mod isa DeviceModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAu16ODeviceModuleFu64(mod.grabber.handle, UInt64(address), out), "device.gcReadPortValueUInt16")
    elseif mod isa StreamModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAu16OStreamModuleFu64(mod.grabber.handle, UInt64(address), out), "stream.gcReadPortValueUInt16")
    elseif mod isa RemoteModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAu16ORemoteModuleFu64(mod.grabber.handle, UInt64(address), out), "remote.gcReadPortValueUInt16")
    end
    return out[]
end

function gc_read_port_value(mod::AbstractModule, address::Integer, ::Type{UInt8})
    out = Ref{UInt8}()
    if mod isa SystemModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAu8OSystemModuleFu64(mod.grabber.handle, UInt64(address), out), "system.gcReadPortValueUInt8")
    elseif mod isa InterfaceModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAu8OInterfaceModuleFu64(mod.grabber.handle, UInt64(address), out), "interface.gcReadPortValueUInt8")
    elseif mod isa DeviceModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAu8ODeviceModuleFu64(mod.grabber.handle, UInt64(address), out), "device.gcReadPortValueUInt8")
    elseif mod isa StreamModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAu8OStreamModuleFu64(mod.grabber.handle, UInt64(address), out), "stream.gcReadPortValueUInt8")
    elseif mod isa RemoteModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAu8ORemoteModuleFu64(mod.grabber.handle, UInt64(address), out), "remote.gcReadPortValueUInt8")
    end
    return out[]
end

function gc_read_port_value(mod::AbstractModule, address::Integer, ::Type{Float64})
    out = Ref{Cdouble}()
    if mod isa SystemModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAdOSystemModuleFu64(mod.grabber.handle, UInt64(address), out), "system.gcReadPortValueFloat64")
    elseif mod isa InterfaceModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAdOInterfaceModuleFu64(mod.grabber.handle, UInt64(address), out), "interface.gcReadPortValueFloat64")
    elseif mod isa DeviceModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAdODeviceModuleFu64(mod.grabber.handle, UInt64(address), out), "device.gcReadPortValueFloat64")
    elseif mod isa StreamModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAdOStreamModuleFu64(mod.grabber.handle, UInt64(address), out), "stream.gcReadPortValueFloat64")
    elseif mod isa RemoteModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAdORemoteModuleFu64(mod.grabber.handle, UInt64(address), out), "remote.gcReadPortValueFloat64")
    end
    return Float64(out[])
end

function gc_read_port_value(mod::AbstractModule, address::Integer, ::Type{Float32})
    out = Ref{Cfloat}()
    if mod isa SystemModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAfOSystemModuleFu64(mod.grabber.handle, UInt64(address), out), "system.gcReadPortValueFloat32")
    elseif mod isa InterfaceModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAfOInterfaceModuleFu64(mod.grabber.handle, UInt64(address), out), "interface.gcReadPortValueFloat32")
    elseif mod isa DeviceModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAfODeviceModuleFu64(mod.grabber.handle, UInt64(address), out), "device.gcReadPortValueFloat32")
    elseif mod isa StreamModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAfOStreamModuleFu64(mod.grabber.handle, UInt64(address), out), "stream.gcReadPortValueFloat32")
    elseif mod isa RemoteModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAfORemoteModuleFu64(mod.grabber.handle, UInt64(address), out), "remote.gcReadPortValueFloat32")
    end
    return Float32(out[])
end
function gc_read_port_value(mod::AbstractModule, address::Integer, ::Type{String})
    return _with_std_string() do str
        if mod isa SystemModule
            _check(LibEGrabber.euEGCOD_gcReadPortValueASsOSystemModuleFu64(mod.grabber.handle, UInt64(address), str), "system.gcReadPortValueString")
        elseif mod isa InterfaceModule
            _check(LibEGrabber.euEGCOD_gcReadPortValueASsOInterfaceModuleFu64(mod.grabber.handle, UInt64(address), str), "interface.gcReadPortValueString")
        elseif mod isa DeviceModule
            _check(LibEGrabber.euEGCOD_gcReadPortValueASsODeviceModuleFu64(mod.grabber.handle, UInt64(address), str), "device.gcReadPortValueString")
        elseif mod isa StreamModule
            _check(LibEGrabber.euEGCOD_gcReadPortValueASsOStreamModuleFu64(mod.grabber.handle, UInt64(address), str), "stream.gcReadPortValueString")
        elseif mod isa RemoteModule
            _check(LibEGrabber.euEGCOD_gcReadPortValueASsORemoteModuleFu64(mod.grabber.handle, UInt64(address), str), "remote.gcReadPortValueString")
        end
        _std_string_to_julia(str)
    end
end

function gc_read_port_value(mod::AbstractModule, address::Integer, ::Type{Vector{String}})
    return _with_vector_std_string() do vec
        if mod isa SystemModule
            _check(LibEGrabber.euEGCOD_gcReadPortValueASv_std_stringOSystemModuleFu64(mod.grabber.handle, UInt64(address), vec), "system.gcReadPortValueStringList")
        elseif mod isa InterfaceModule
            _check(LibEGrabber.euEGCOD_gcReadPortValueASv_std_stringOInterfaceModuleFu64(mod.grabber.handle, UInt64(address), vec), "interface.gcReadPortValueStringList")
        elseif mod isa DeviceModule
            _check(LibEGrabber.euEGCOD_gcReadPortValueASv_std_stringODeviceModuleFu64(mod.grabber.handle, UInt64(address), vec), "device.gcReadPortValueStringList")
        elseif mod isa StreamModule
            _check(LibEGrabber.euEGCOD_gcReadPortValueASv_std_stringOStreamModuleFu64(mod.grabber.handle, UInt64(address), vec), "stream.gcReadPortValueStringList")
        elseif mod isa RemoteModule
            _check(LibEGrabber.euEGCOD_gcReadPortValueASv_std_stringORemoteModuleFu64(mod.grabber.handle, UInt64(address), vec), "remote.gcReadPortValueStringList")
        end
        _vector_std_string_to_julia(vec)
    end
end

function gc_read_port_value(mod::AbstractModule, address::Integer, ::Type{Vector{UInt8}})
    return _with_vector_char() do vec
        if mod isa SystemModule
            _check(LibEGrabber.euEGCOD_gcReadPortValueASvcOSystemModuleFu64(mod.grabber.handle, UInt64(address), vec), "system.gcReadPortValueBuffer")
        elseif mod isa InterfaceModule
            _check(LibEGrabber.euEGCOD_gcReadPortValueASvcOInterfaceModuleFu64(mod.grabber.handle, UInt64(address), vec), "interface.gcReadPortValueBuffer")
        elseif mod isa DeviceModule
            _check(LibEGrabber.euEGCOD_gcReadPortValueASvcODeviceModuleFu64(mod.grabber.handle, UInt64(address), vec), "device.gcReadPortValueBuffer")
        elseif mod isa StreamModule
            _check(LibEGrabber.euEGCOD_gcReadPortValueASvcOStreamModuleFu64(mod.grabber.handle, UInt64(address), vec), "stream.gcReadPortValueBuffer")
        elseif mod isa RemoteModule
            _check(LibEGrabber.euEGCOD_gcReadPortValueASvcORemoteModuleFu64(mod.grabber.handle, UInt64(address), vec), "remote.gcReadPortValueBuffer")
        end
        _vector_char_to_julia(vec)
    end
end

function gc_read_port_value(mod::AbstractModule, address::Integer, ::Type{Ptr{Cvoid}})
    out = Ref{Cstring}()
    if mod isa SystemModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAcptrOSystemModuleFu64(mod.grabber.handle, UInt64(address), out), "system.gcReadPortValuePtr")
    elseif mod isa InterfaceModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAcptrOInterfaceModuleFu64(mod.grabber.handle, UInt64(address), out), "interface.gcReadPortValuePtr")
    elseif mod isa DeviceModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAcptrODeviceModuleFu64(mod.grabber.handle, UInt64(address), out), "device.gcReadPortValuePtr")
    elseif mod isa StreamModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAcptrOStreamModuleFu64(mod.grabber.handle, UInt64(address), out), "stream.gcReadPortValuePtr")
    elseif mod isa RemoteModule
        _check(LibEGrabber.euEGCOD_gcReadPortValueAcptrORemoteModuleFu64(mod.grabber.handle, UInt64(address), out), "remote.gcReadPortValuePtr")
    end
    return convert(Ptr{Cvoid}, out[])
end

function gc_write_port_value(mod::AbstractModule, address::Integer, value::Integer)
    if value isa Int8
        if mod isa SystemModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWi8OSystemModuleFu64i8(mod.grabber.handle, UInt64(address), Int8(value)), "system.gcWritePortValueInt8")
        elseif mod isa InterfaceModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWi8OInterfaceModuleFu64i8(mod.grabber.handle, UInt64(address), Int8(value)), "interface.gcWritePortValueInt8")
        elseif mod isa DeviceModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWi8ODeviceModuleFu64i8(mod.grabber.handle, UInt64(address), Int8(value)), "device.gcWritePortValueInt8")
        elseif mod isa StreamModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWi8OStreamModuleFu64i8(mod.grabber.handle, UInt64(address), Int8(value)), "stream.gcWritePortValueInt8")
        elseif mod isa RemoteModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWi8ORemoteModuleFu64i8(mod.grabber.handle, UInt64(address), Int8(value)), "remote.gcWritePortValueInt8")
        end
    elseif value isa Int16
        if mod isa SystemModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWi16OSystemModuleFu64i16(mod.grabber.handle, UInt64(address), Int16(value)), "system.gcWritePortValueInt16")
        elseif mod isa InterfaceModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWi16OInterfaceModuleFu64i16(mod.grabber.handle, UInt64(address), Int16(value)), "interface.gcWritePortValueInt16")
        elseif mod isa DeviceModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWi16ODeviceModuleFu64i16(mod.grabber.handle, UInt64(address), Int16(value)), "device.gcWritePortValueInt16")
        elseif mod isa StreamModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWi16OStreamModuleFu64i16(mod.grabber.handle, UInt64(address), Int16(value)), "stream.gcWritePortValueInt16")
        elseif mod isa RemoteModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWi16ORemoteModuleFu64i16(mod.grabber.handle, UInt64(address), Int16(value)), "remote.gcWritePortValueInt16")
        end
    else
        if mod isa SystemModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWi64OSystemModuleFu64i64(mod.grabber.handle, UInt64(address), Int64(value)), "system.gcWritePortValueInt64")
        elseif mod isa InterfaceModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWi64OInterfaceModuleFu64i64(mod.grabber.handle, UInt64(address), Int64(value)), "interface.gcWritePortValueInt64")
        elseif mod isa DeviceModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWi64ODeviceModuleFu64i64(mod.grabber.handle, UInt64(address), Int64(value)), "device.gcWritePortValueInt64")
        elseif mod isa StreamModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWi64OStreamModuleFu64i64(mod.grabber.handle, UInt64(address), Int64(value)), "stream.gcWritePortValueInt64")
        elseif mod isa RemoteModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWi64ORemoteModuleFu64i64(mod.grabber.handle, UInt64(address), Int64(value)), "remote.gcWritePortValueInt64")
        end
    end
    return nothing
end

function gc_write_port_value(mod::AbstractModule, address::Integer, value::AbstractFloat)
    if mod isa SystemModule
        _check(LibEGrabber.euEGCOD_gcWritePortValueWdOSystemModuleFu64d(mod.grabber.handle, UInt64(address), Cdouble(value)), "system.gcWritePortValueFloat64")
    elseif mod isa InterfaceModule
        _check(LibEGrabber.euEGCOD_gcWritePortValueWdOInterfaceModuleFu64d(mod.grabber.handle, UInt64(address), Cdouble(value)), "interface.gcWritePortValueFloat64")
    elseif mod isa DeviceModule
        _check(LibEGrabber.euEGCOD_gcWritePortValueWdODeviceModuleFu64d(mod.grabber.handle, UInt64(address), Cdouble(value)), "device.gcWritePortValueFloat64")
    elseif mod isa StreamModule
        _check(LibEGrabber.euEGCOD_gcWritePortValueWdOStreamModuleFu64d(mod.grabber.handle, UInt64(address), Cdouble(value)), "stream.gcWritePortValueFloat64")
    elseif mod isa RemoteModule
        _check(LibEGrabber.euEGCOD_gcWritePortValueWdORemoteModuleFu64d(mod.grabber.handle, UInt64(address), Cdouble(value)), "remote.gcWritePortValueFloat64")
    end
    return nothing
end

function gc_write_port_value(mod::AbstractModule, address::Integer, value::Unsigned)
    if value isa UInt8
        if mod isa SystemModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWu8OSystemModuleFu64u8(mod.grabber.handle, UInt64(address), UInt8(value)), "system.gcWritePortValueUInt8")
        elseif mod isa InterfaceModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWu8OInterfaceModuleFu64u8(mod.grabber.handle, UInt64(address), UInt8(value)), "interface.gcWritePortValueUInt8")
        elseif mod isa DeviceModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWu8ODeviceModuleFu64u8(mod.grabber.handle, UInt64(address), UInt8(value)), "device.gcWritePortValueUInt8")
        elseif mod isa StreamModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWu8OStreamModuleFu64u8(mod.grabber.handle, UInt64(address), UInt8(value)), "stream.gcWritePortValueUInt8")
        elseif mod isa RemoteModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWu8ORemoteModuleFu64u8(mod.grabber.handle, UInt64(address), UInt8(value)), "remote.gcWritePortValueUInt8")
        end
    elseif value isa UInt16
        if mod isa SystemModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWu16OSystemModuleFu64u16(mod.grabber.handle, UInt64(address), UInt16(value)), "system.gcWritePortValueUInt16")
        elseif mod isa InterfaceModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWu16OInterfaceModuleFu64u16(mod.grabber.handle, UInt64(address), UInt16(value)), "interface.gcWritePortValueUInt16")
        elseif mod isa DeviceModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWu16ODeviceModuleFu64u16(mod.grabber.handle, UInt64(address), UInt16(value)), "device.gcWritePortValueUInt16")
        elseif mod isa StreamModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWu16OStreamModuleFu64u16(mod.grabber.handle, UInt64(address), UInt16(value)), "stream.gcWritePortValueUInt16")
        elseif mod isa RemoteModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWu16ORemoteModuleFu64u16(mod.grabber.handle, UInt64(address), UInt16(value)), "remote.gcWritePortValueUInt16")
        end
    elseif value isa UInt32
        if mod isa SystemModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWu32OSystemModuleFu64u32(mod.grabber.handle, UInt64(address), UInt32(value)), "system.gcWritePortValueUInt32")
        elseif mod isa InterfaceModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWu32OInterfaceModuleFu64u32(mod.grabber.handle, UInt64(address), UInt32(value)), "interface.gcWritePortValueUInt32")
        elseif mod isa DeviceModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWu32ODeviceModuleFu64u32(mod.grabber.handle, UInt64(address), UInt32(value)), "device.gcWritePortValueUInt32")
        elseif mod isa StreamModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWu32OStreamModuleFu64u32(mod.grabber.handle, UInt64(address), UInt32(value)), "stream.gcWritePortValueUInt32")
        elseif mod isa RemoteModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWu32ORemoteModuleFu64u32(mod.grabber.handle, UInt64(address), UInt32(value)), "remote.gcWritePortValueUInt32")
        end
    else
        if mod isa SystemModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWu64OSystemModuleFu64u64(mod.grabber.handle, UInt64(address), UInt64(value)), "system.gcWritePortValueUInt64")
        elseif mod isa InterfaceModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWu64OInterfaceModuleFu64u64(mod.grabber.handle, UInt64(address), UInt64(value)), "interface.gcWritePortValueUInt64")
        elseif mod isa DeviceModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWu64ODeviceModuleFu64u64(mod.grabber.handle, UInt64(address), UInt64(value)), "device.gcWritePortValueUInt64")
        elseif mod isa StreamModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWu64OStreamModuleFu64u64(mod.grabber.handle, UInt64(address), UInt64(value)), "stream.gcWritePortValueUInt64")
        elseif mod isa RemoteModule
            _check(LibEGrabber.euEGCOD_gcWritePortValueWu64ORemoteModuleFu64u64(mod.grabber.handle, UInt64(address), UInt64(value)), "remote.gcWritePortValueUInt64")
        end
    end
    return nothing
end

function gc_write_port_value(mod::AbstractModule, address::Integer, value::Float32)
    if mod isa SystemModule
        _check(LibEGrabber.euEGCOD_gcWritePortValueWfOSystemModuleFu64f(mod.grabber.handle, UInt64(address), Cfloat(value)), "system.gcWritePortValueFloat32")
    elseif mod isa InterfaceModule
        _check(LibEGrabber.euEGCOD_gcWritePortValueWfOInterfaceModuleFu64f(mod.grabber.handle, UInt64(address), Cfloat(value)), "interface.gcWritePortValueFloat32")
    elseif mod isa DeviceModule
        _check(LibEGrabber.euEGCOD_gcWritePortValueWfODeviceModuleFu64f(mod.grabber.handle, UInt64(address), Cfloat(value)), "device.gcWritePortValueFloat32")
    elseif mod isa StreamModule
        _check(LibEGrabber.euEGCOD_gcWritePortValueWfOStreamModuleFu64f(mod.grabber.handle, UInt64(address), Cfloat(value)), "stream.gcWritePortValueFloat32")
    elseif mod isa RemoteModule
        _check(LibEGrabber.euEGCOD_gcWritePortValueWfORemoteModuleFu64f(mod.grabber.handle, UInt64(address), Cfloat(value)), "remote.gcWritePortValueFloat32")
    end
    return nothing
end

function gc_read_port_string(mod::AbstractModule, address::Integer, size::Integer)
    data = gc_read_port(mod, address, size)
    nul = findfirst(==(0x00), data)
    if nul === nothing
        return String(copy(data))
    end
    return String(copy(data[1:(nul - 1)]))
end

mutable struct EGrabberGenICam
    grabber::AbstractGrabber
    system::Union{SystemModule,Nothing}
    interface::Union{InterfaceModule,Nothing}
    device::Union{DeviceModule,Nothing}
    remote::Union{RemoteModule,Nothing}
    stream::Union{StreamModule,Nothing}
end

function EGrabberGenICam(grabber::AbstractGrabber, ix::Integer=0)
    grabber = grabber::EGrabber
    sys = Ref{LibEGrabber.PORT_HANDLE}()
    ifh = Ref{LibEGrabber.PORT_HANDLE}()
    dev = Ref{LibEGrabber.PORT_HANDLE}()
    rem = Ref{LibEGrabber.PORT_HANDLE}()
    ds = Ref{LibEGrabber.PORT_HANDLE}()
    _check(LibEGrabber.euEGCOD_getSystemPortFi(grabber.handle, Cint(ix), sys), "systemPort")
    _check(LibEGrabber.euEGCOD_getInterfacePortFi(grabber.handle, Cint(ix), ifh), "interfacePort")
    _check(LibEGrabber.euEGCOD_getDevicePortFi(grabber.handle, Cint(ix), dev), "devicePort")
    _check(LibEGrabber.euEGCOD_getRemotePortFi(grabber.handle, Cint(ix), rem), "remotePort")
    _check(LibEGrabber.euEGCOD_getStreamPortFi(grabber.handle, Cint(ix), ds), "streamPort")
    return EGrabberGenICam(
        grabber,
        sys[] == C_NULL ? nothing : SystemModule(grabber),
        ifh[] == C_NULL ? nothing : InterfaceModule(grabber),
        dev[] == C_NULL ? nothing : DeviceModule(grabber),
        rem[] == C_NULL ? nothing : RemoteModule(grabber),
        ds[] == C_NULL ? nothing : StreamModule(grabber),
    )
end

mutable struct EGrabber <: AbstractGrabber
    handle::LibEGrabber.Eur_EGrabber_CallbackOnDemand
    gentl::EGenTL
    system::Union{SystemModule,Nothing}
    interface::Union{InterfaceModule,Nothing}
    device::Union{DeviceModule,Nothing}
    remote::Union{RemoteModule,Nothing}
    stream::Union{StreamModule,Nothing}
    grabber_count::Int
    buffers::IdDict{Any,Any}
    buffer_lock::ReentrantLock
    callback_failures::Dict{Any,Any}
    contexts::Dict{Any,Any}
end

function _setup_modules(grabber::EGrabber)
    sys = Ref{LibEGrabber.PORT_HANDLE}()
    ifh = Ref{LibEGrabber.PORT_HANDLE}()
    dev = Ref{LibEGrabber.PORT_HANDLE}()
    rem = Ref{LibEGrabber.PORT_HANDLE}()
    ds = Ref{LibEGrabber.PORT_HANDLE}()
    _check(LibEGrabber.euEGCOD_getSystemPortFi(grabber.handle, Cint(0), sys), "systemPort")
    _check(LibEGrabber.euEGCOD_getInterfacePortFi(grabber.handle, Cint(0), ifh), "interfacePort")
    _check(LibEGrabber.euEGCOD_getDevicePortFi(grabber.handle, Cint(0), dev), "devicePort")
    _check(LibEGrabber.euEGCOD_getRemotePortFi(grabber.handle, Cint(0), rem), "remotePort")
    _check(LibEGrabber.euEGCOD_getStreamPortFi(grabber.handle, Cint(0), ds), "streamPort")
    grabber.system = sys[] == C_NULL ? nothing : SystemModule(grabber)
    grabber.interface = ifh[] == C_NULL ? nothing : InterfaceModule(grabber)
    grabber.device = dev[] == C_NULL ? nothing : DeviceModule(grabber)
    grabber.remote = rem[] == C_NULL ? nothing : RemoteModule(grabber)
    grabber.stream = ds[] == C_NULL ? nothing : StreamModule(grabber)
    return grabber
end

struct EGrabberGenICamList
    grabber::EGrabber
end

Base.length(list::EGrabberGenICamList) = list.grabber.grabber_count

function Base.getindex(list::EGrabberGenICamList, ix::Integer)
    return EGrabberGenICam(list.grabber, ix - 1)
end

function Base.getproperty(grabber::EGrabber, name::Symbol)
    if name === :grabbers
        return EGrabberGenICamList(grabber)
    end
    return getfield(grabber, name)
end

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

function EGrabber(
    data;
    interface::Union{Integer,Nothing}=0,
    device::Union{Integer,Nothing}=0,
    data_stream::Union{Integer,Nothing}=0,
    device_open_flags=LibEGrabber.DEVICE_ACCESS_CONTROL,
    remote_required::Bool=true,
)
    out = Ref{LibEGrabber.Eur_EGrabber_CallbackOnDemand}()
    if data isa EGenTL
        ii = interface === nothing ? -1 : Int(interface)
        di = device === nothing ? -1 : Int(device)
        si = data_stream === nothing ? -1 : Int(data_stream)
        _check(
            LibEGrabber.euEGCOD_createFEur_EGenTLiiiDAFb8(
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
        gentl = data
        grabber_count = 1
    elseif data isa EGrabberInfo
        _check(
            LibEGrabber.euEGCOD_createFEurEGInfoDAFb8(
                data.handle,
                Cint(Int(device_open_flags)),
                _to_bool8(remote_required),
                out,
            ),
            "EGrabber(EGrabberInfo)",
        )
        gentl = data.gentl
        grabber_count = 1
    elseif data isa EGrabberCameraInfo
        _check(
            LibEGrabber.euEGCOD_createFEurEGCameraInfoDAF(
                data.handle,
                Cint(Int(device_open_flags)),
                out,
            ),
            "EGrabber(EGrabberCameraInfo)",
        )
        gentl = data.gentl
        grabber_count = length(data.grabbers)
    else
        throw(ArgumentError("unsupported EGrabber constructor data type"))
    end
    grabber = EGrabber(out[], gentl, nothing, nothing, nothing, nothing, nothing, grabber_count, IdDict{Any,Any}(), ReentrantLock(), Dict{Any,Any}(), Dict{Any,Any}())
    finalizer(grabber) do g
        LibEGrabber.euEGCOD_shutdown(g.handle)
    end
    return _setup_modules(grabber)
end

mutable struct BufferIndexRange
    handle::LibEGrabber.Eur_BufferIndexRange
end

function BufferIndexRange()
    out = Ref{LibEGrabber.Eur_BufferIndexRange}()
    _check(LibEGrabber.euBufferIndexRange_create(out), "BufferIndexRange")
    obj = BufferIndexRange(out[])
    finalizer(obj) do o
        LibEGrabber.euBufferIndexRange_destroy(o.handle)
    end
    return obj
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

mutable struct GenTLMemory
    handle::LibEGrabber.Eur_GenTLMemory
    buffer_size::Int
    user_pointer::Ptr{Cvoid}
end

function GenTLMemory(; buffer_size::Integer=0, user_pointer::Ptr{Cvoid}=C_NULL)
    out = Ref{LibEGrabber.Eur_GenTLMemory}()
    if buffer_size == 0 && user_pointer == C_NULL
        _check(LibEGrabber.euGenTLMemory_create(out), "GenTLMemory.create")
    else
        _check(LibEGrabber.euGenTLMemory_createFsvp(Csize_t(buffer_size), user_pointer, out), "GenTLMemory.create")
    end
    obj = GenTLMemory(out[], Int(buffer_size), user_pointer)
    finalizer(obj) do o
        LibEGrabber.euGenTLMemory_destroy(o.handle)
    end
    return obj
end

mutable struct UserMemory
    handle::LibEGrabber.Eur_UserMemory
    buffer::Any
    size::Int
    user_pointer::Ptr{Cvoid}
end

function UserMemory(buffer::AbstractVector{UInt8}; user_pointer::Ptr{Cvoid}=C_NULL)
    size = length(buffer) * Base.elsize(buffer)
    out = Ref{LibEGrabber.Eur_UserMemory}()
    ptr = pointer(buffer)
    if user_pointer == C_NULL
        _check(LibEGrabber.euUserMemory_createFvps(ptr, Csize_t(size), out), "UserMemory.create")
    else
        _check(LibEGrabber.euUserMemory_createFvpsvp(ptr, Csize_t(size), user_pointer, out), "UserMemory.create")
    end
    obj = UserMemory(out[], buffer, size, user_pointer)
    finalizer(obj) do o
        LibEGrabber.euUserMemory_destroy(o.handle)
    end
    return obj
end

mutable struct BusMemory
    handle::LibEGrabber.Eur_BusMemory
    bus_address::UInt64
    size::Int
    user_pointer::Ptr{Cvoid}
end

function BusMemory(bus_address::Integer, size::Integer; user_pointer::Ptr{Cvoid}=C_NULL)
    out = Ref{LibEGrabber.Eur_BusMemory}()
    _check(LibEGrabber.euBusMemory_createFu64svp(UInt64(bus_address), Csize_t(size), user_pointer, out), "BusMemory.create")
    obj = BusMemory(out[], UInt64(bus_address), Int(size), user_pointer)
    finalizer(obj) do o
        LibEGrabber.euBusMemory_destroy(o.handle)
    end
    return obj
end

mutable struct NvidiaRdmaMemory
    handle::LibEGrabber.Eur_NvidiaRdmaMemory
    device_address::Ptr{Cvoid}
    size::Int
    user_pointer::Ptr{Cvoid}
end

function NvidiaRdmaMemory(device_address::Ptr{Cvoid}, size::Integer; user_pointer::Ptr{Cvoid}=C_NULL)
    out = Ref{LibEGrabber.Eur_NvidiaRdmaMemory}()
    _check(LibEGrabber.euNvidiaRdmaMemory_createFvpsvp(device_address, Csize_t(size), user_pointer, out), "NvidiaRdmaMemory.create")
    obj = NvidiaRdmaMemory(out[], device_address, Int(size), user_pointer)
    finalizer(obj) do o
        LibEGrabber.euNvidiaRdmaMemory_destroy(o.handle)
    end
    return obj
end

mutable struct UserMemoryArray
    handle::LibEGrabber.Eur_UserMemoryArray
    memory::UserMemory
    buffer_size::Int
end

function UserMemoryArray(memory::UserMemory, buffer_size::Integer)
    out = Ref{LibEGrabber.Eur_UserMemoryArray}()
    _check(LibEGrabber.euUserMemoryArray_createFEur_UserMemorys(memory.handle, Csize_t(buffer_size), out), "UserMemoryArray.create")
    obj = UserMemoryArray(out[], memory, Int(buffer_size))
    finalizer(obj) do o
        LibEGrabber.euUserMemoryArray_destroy(o.handle)
    end
    return obj
end

function announce_and_queue(grabber::EGrabber, memory::GenTLMemory; buffer_count::Integer=1)
    bir = BufferIndexRange()
    if buffer_count == 1
        _check(LibEGrabber.euEGCOD_announceAndQueueFEur_GenTLMemory(grabber.handle, memory.handle, Ref(bir.handle)), "announceAndQueue")
    else
        _check(LibEGrabber.euEGCOD_announceAndQueueFEur_GenTLMemorys(grabber.handle, memory.handle, Csize_t(buffer_count), Ref(bir.handle)), "announceAndQueue")
    end
    return bir
end

function announce_and_queue(grabber::EGrabber, memory::UserMemory)
    bir = BufferIndexRange()
    lock(grabber.buffer_lock)
    try
        _check(LibEGrabber.euEGCOD_announceAndQueueFEur_UserMemory(grabber.handle, memory.handle, Ref(bir.handle)), "announceAndQueue")
        grabber.buffers[bir] = memory
    finally
        unlock(grabber.buffer_lock)
    end
    return bir
end

function announce_and_queue(grabber::EGrabber, memory::UserMemoryArray; reverse::Bool=false)
    bir = BufferIndexRange()
    lock(grabber.buffer_lock)
    try
        _check(LibEGrabber.euEGCOD_announceAndQueueFEur_UserMemoryArrayb8(grabber.handle, memory.handle, _to_bool8(reverse), Ref(bir.handle)), "announceAndQueue")
        grabber.buffers[bir] = memory.memory
    finally
        unlock(grabber.buffer_lock)
    end
    return bir
end

function announce_and_queue(grabber::EGrabber, memory::BusMemory)
    bir = BufferIndexRange()
    _check(LibEGrabber.euEGCOD_announceAndQueueFEur_BusMemory(grabber.handle, memory.handle, Ref(bir.handle)), "announceAndQueue")
    return bir
end

function announce_and_queue(grabber::EGrabber, memory::NvidiaRdmaMemory)
    bir = BufferIndexRange()
    _check(LibEGrabber.euEGCOD_announceAndQueueFEur_NvidiaRdmaMemory(grabber.handle, memory.handle, Ref(bir.handle)), "announceAndQueue")
    return bir
end

function flush_buffers(grabber::EGrabber; operation::LibEGrabber.ACQ_QUEUE_TYPE=LibEGrabber.ACQ_QUEUE_ALL_TO_INPUT)
    _check(LibEGrabber.euEGCOD_flushBuffersFAQT(grabber.handle, operation), "flushBuffers")
    return nothing
end

function reset_buffer_queue(grabber::EGrabber, range::Union{BufferIndexRange,Nothing}=nothing)
    if range === nothing
        _check(LibEGrabber.euEGCOD_resetBufferQueue(grabber.handle), "resetBufferQueue")
    else
        _check(LibEGrabber.euEGCOD_resetBufferQueueFEur_BufferIndexRange(grabber.handle, range.handle), "resetBufferQueue")
    end
    return nothing
end

function queue(grabber::EGrabber, range::BufferIndexRange)
    _check(LibEGrabber.euEGCOD_queueFEur_BufferIndexRange(grabber.handle, range.handle), "queue")
    return nothing
end

function revoke(grabber::EGrabber, range::BufferIndexRange)
    _check(LibEGrabber.euEGCOD_revokeFEur_BufferIndexRange(grabber.handle, range.handle), "revoke")
    lock(grabber.buffer_lock)
    try
        delete!(grabber.buffers, range)
    finally
        unlock(grabber.buffer_lock)
    end
    return nothing
end

function realloc_buffers(grabber::EGrabber, buffer_count::Integer, buffer_size::Integer=0)
    bir = BufferIndexRange()
    _check(
        LibEGrabber.euEGCOD_reallocBuffersFss(
            grabber.handle,
            Csize_t(buffer_count),
            Csize_t(buffer_size),
            Ref(bir.handle),
        ),
        "reallocBuffers",
    )
    return bir
end

start!(grabber::EGrabber; frame_count::UInt64=LibEGrabber.GENTL_INFINITE, control_remote_device::Bool=true) =
    _check(LibEGrabber.euEGCOD_startFu64b8(grabber.handle, frame_count, _to_bool8(control_remote_device)), "start")

stop!(grabber::EGrabber) = _check(LibEGrabber.euEGCOD_stop(grabber.handle), "stop")

function get_width(grabber::EGrabber)
    out = Ref{Csize_t}()
    _check(LibEGrabber.euEGCOD_getWidth(grabber.handle, out), "getWidth")
    return Int(out[])
end

function get_height(grabber::EGrabber)
    out = Ref{Csize_t}()
    _check(LibEGrabber.euEGCOD_getHeight(grabber.handle, out), "getHeight")
    return Int(out[])
end

function get_payload_size(grabber::EGrabber)
    out = Ref{Csize_t}()
    _check(LibEGrabber.euEGCOD_getPayloadSize(grabber.handle, out), "getPayloadSize")
    return Int(out[])
end

function get_pixel_format(grabber::EGrabber)
    return _with_std_string() do str
        _check(LibEGrabber.euEGCOD_getPixelFormat(grabber.handle, str), "getPixelFormat")
        _std_string_to_julia(str)
    end
end

function run_script(grabber::EGrabber, script::AbstractString)
    sys = Ref{LibEGrabber.PORT_HANDLE}()
    ifh = Ref{LibEGrabber.PORT_HANDLE}()
    dev = Ref{LibEGrabber.PORT_HANDLE}()
    rem = Ref{LibEGrabber.PORT_HANDLE}()
    ds = Ref{LibEGrabber.PORT_HANDLE}()
    _check(LibEGrabber.euEGCOD_getSystemPortFi(grabber.handle, Cint(0), sys), "systemPort")
    _check(LibEGrabber.euEGCOD_getInterfacePortFi(grabber.handle, Cint(0), ifh), "interfacePort")
    _check(LibEGrabber.euEGCOD_getDevicePortFi(grabber.handle, Cint(0), dev), "devicePort")
    _check(LibEGrabber.euEGCOD_getRemotePortFi(grabber.handle, Cint(0), rem), "remotePort")
    _check(LibEGrabber.euEGCOD_getStreamPortFi(grabber.handle, Cint(0), ds), "streamPort")
    port = ds[] != C_NULL ? ds[] : (dev[] != C_NULL ? dev[] : (ifh[] != C_NULL ? ifh[] : sys[]))
    _check(LibEGrabber.euEGenTL_genapiRunScriptFPHccp(grabber.gentl.handle, port, script), "genapiRunScript")
    return nothing
end

function interrupt_script(grabber::EGrabber, script_id::AbstractString)
    _check(LibEGrabber.euEGenTL_genapiInterruptScriptFccp(grabber.gentl.handle, script_id), "genapiInterruptScript")
    return nothing
end

function memento(grabber::EGrabber, text::AbstractString; verbosity::Integer=LibEGrabber.MEMENTO_VERBOSITY_INFO, kind::Integer=0)
    _check(LibEGrabber.euEGCOD_mementoFucucccp(grabber.handle, Cuchar(verbosity), Cuchar(kind), text), "memento")
    return nothing
end

memento_wave_up(grabber::EGrabber, id::Integer; kind::Integer=0) =
    _check(LibEGrabber.euEGCOD_mementoWaveUpFucuc(grabber.handle, Cuchar(kind), Cuchar(id)), "mementoWaveUp")

memento_wave_down(grabber::EGrabber, id::Integer; kind::Integer=0) =
    _check(LibEGrabber.euEGCOD_mementoWaveDownFucuc(grabber.handle, Cuchar(kind), Cuchar(id)), "mementoWaveDown")

memento_wave_reset(grabber::EGrabber, id::Integer; kind::Integer=0) =
    _check(LibEGrabber.euEGCOD_mementoWaveResetFucuc(grabber.handle, Cuchar(kind), Cuchar(id)), "mementoWaveReset")

memento_wave_value(grabber::EGrabber, id::Integer, value::Integer; kind::Integer=0) =
    _check(LibEGrabber.euEGCOD_mementoWaveValueFucucu64(grabber.handle, Cuchar(kind), Cuchar(id), UInt64(value)), "mementoWaveValue")

memento_wave_no_value(grabber::EGrabber, id::Integer; kind::Integer=0) =
    _check(LibEGrabber.euEGCOD_mementoWaveNoValueFucuc(grabber.handle, Cuchar(kind), Cuchar(id)), "mementoWaveNoValue")

function should_reannounce_buffers(grabber::EGrabber)
    out = Ref{LibEGrabber.bool8_t}()
    _check(LibEGrabber.euEGCOD_shouldReannounceBuffers(grabber.handle, out), "shouldReannounceBuffers")
    return out[] != 0
end

function should_realloc_buffers(grabber::EGrabber)
    out = Ref{LibEGrabber.bool8_t}()
    _check(LibEGrabber.euEGCOD_shouldReallocBuffers(grabber.handle, out), "shouldReallocBuffers")
    return out[] != 0
end

function _grabber_buffer_info_datatype(grabber::EGrabber, buffer_index::Integer, cmd::Integer)
    info = Ref{LibEGrabber.Eur_InfoCommandInfo}()
    _check(LibEGrabber.euEGCOD_getBufferInfoA_CINFOFsBIC(grabber.handle, Csize_t(buffer_index), Cint(cmd), info), "getBufferInfo")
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
            _check(LibEGrabber.euEGCOD_getBufferInfoASsFsBIC(grabber.handle, Csize_t(buffer_index), Cint(cmd), str), "getBufferInfoString")
            _std_string_to_julia(str)
        end
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_STRINGLIST
        return _with_vector_std_string() do vec
            _check(LibEGrabber.euEGCOD_getBufferInfoASv_std_stringFsBIC(grabber.handle, Csize_t(buffer_index), Cint(cmd), vec), "getBufferInfoStringList")
            _vector_std_string_to_julia(vec)
        end
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_BUFFER
        return _with_vector_char() do vec
            _check(LibEGrabber.euEGCOD_getBufferInfoASvcFsBIC(grabber.handle, Csize_t(buffer_index), Cint(cmd), vec), "getBufferInfoBuffer")
            _vector_char_to_julia(vec)
        end
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_BOOL8
        out = Ref{LibEGrabber.bool8_t}()
        _check(LibEGrabber.euEGCOD_getBufferInfoAb8FsBIC(grabber.handle, Csize_t(buffer_index), Cint(cmd), out), "getBufferInfoBool")
        return out[] != 0
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_SIZET
        out = Ref{Csize_t}()
        _check(LibEGrabber.euEGCOD_getBufferInfoAsFsBIC(grabber.handle, Csize_t(buffer_index), Cint(cmd), out), "getBufferInfoSize")
        return Int(out[])
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_INT16
        out = Ref{Int16}()
        _check(LibEGrabber.euEGCOD_getBufferInfoAi16FsBIC(grabber.handle, Csize_t(buffer_index), Cint(cmd), out), "getBufferInfoInt16")
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_INT8
        out = Ref{Int8}()
        _check(LibEGrabber.euEGCOD_getBufferInfoAi8FsBIC(grabber.handle, Csize_t(buffer_index), Cint(cmd), out), "getBufferInfoInt8")
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_INT64
        out = Ref{Int64}()
        _check(LibEGrabber.euEGCOD_getBufferInfoAi64FsBIC(grabber.handle, Csize_t(buffer_index), Cint(cmd), out), "getBufferInfoInt64")
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_UINT16
        out = Ref{UInt16}()
        _check(LibEGrabber.euEGCOD_getBufferInfoAu16FsBIC(grabber.handle, Csize_t(buffer_index), Cint(cmd), out), "getBufferInfoUInt16")
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_UINT8
        out = Ref{UInt8}()
        _check(LibEGrabber.euEGCOD_getBufferInfoAu8FsBIC(grabber.handle, Csize_t(buffer_index), Cint(cmd), out), "getBufferInfoUInt8")
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_UINT64
        out = Ref{UInt64}()
        _check(LibEGrabber.euEGCOD_getBufferInfoAu64FsBIC(grabber.handle, Csize_t(buffer_index), Cint(cmd), out), "getBufferInfoUInt64")
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_FLOAT64
        out = Ref{Cdouble}()
        _check(LibEGrabber.euEGCOD_getBufferInfoAdFsBIC(grabber.handle, Csize_t(buffer_index), Cint(cmd), out), "getBufferInfoFloat64")
        return Float64(out[])
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_PTR
        out = Ref{Ptr{Cvoid}}()
        _check(LibEGrabber.euEGCOD_getBufferInfoAvptrFsBIC(grabber.handle, Csize_t(buffer_index), Cint(cmd), out), "getBufferInfoPtr")
        return out[]
    end
    throw(ArgumentError("unsupported info datatype $(info_datatype)"))
end

function get_buffer_data(grabber::EGrabber, buffer_index::Integer)
    out = Ref{LibEGrabber.Eur_NewBufferData}()
    _check(LibEGrabber.euEGCOD_getBufferDataFs(grabber.handle, Csize_t(buffer_index), out), "getBufferData")
    return NewBufferData(out[])
end

"""NewBufferData container for zero-allocation pop!."""
mutable struct NewBufferData
    ref::Base.RefValue{LibEGrabber.Eur_NewBufferData}
end

function NewBufferData()
    out = Ref{LibEGrabber.Eur_NewBufferData}()
    _check(LibEGrabber.euNewBufferData_create(out), "NewBufferData")
    obj = NewBufferData(out)
    finalizer(obj) do o
        LibEGrabber.euNewBufferData_destroy(o.ref[])
    end
    return obj
end

function NewBufferData(handle::LibEGrabber.Eur_NewBufferData)
    obj = NewBufferData(Ref(handle))
    finalizer(obj) do o
        LibEGrabber.euNewBufferData_destroy(o.ref[])
    end
    return obj
end

function _newbuffer_data_struct(nbd::NewBufferData)
    ptr = Ref{Ptr{LibEGrabber.Euresys_NewBufferData_s}}()
    _check(LibEGrabber.euNewBufferDataANewBufferData(nbd.ref[], ptr), "NewBufferData.view")
    return unsafe_load(ptr[])
end

function Base.getproperty(nbd::NewBufferData, name::Symbol)
    if name === :ref
        return getfield(nbd, :ref)
    end
    data = _newbuffer_data_struct(nbd)
    return getproperty(data, name)
end

"""Pop into a preallocated NewBufferData (zero allocations)."""
function pop!(grabber::EGrabber, nbd::NewBufferData; timeout::UInt64=LibEGrabber.GENTL_INFINITE)
    _check(LibEGrabber.euEGCOD_popFu64(grabber.handle, timeout, nbd.ref), "pop")
    return nbd
end

"""Pop a new buffer event and return a NewBufferData object (allocating)."""
function pop(grabber::EGrabber; timeout::UInt64=LibEGrabber.GENTL_INFINITE)
    nbd = NewBufferData()
    pop!(grabber, nbd, timeout=timeout)
    return nbd
end

cancel_pop(grabber::EGrabber) = _check(LibEGrabber.euEGCOD_cancelPop(grabber.handle), "cancelPop")

"""Buffer wrapper around Eur_Buffer (use grab! for zero allocations)."""
mutable struct Buffer
    ref::Base.RefValue{LibEGrabber.Eur_Buffer}
    grabber::EGrabber
    nbd::NewBufferData
    pushed::Bool
end

function Buffer(grabber::EGrabber; nbd::NewBufferData=NewBufferData(), timeout::UInt64=LibEGrabber.GENTL_INFINITE)
    pop!(grabber, nbd, timeout=timeout)
    out = Ref{LibEGrabber.Eur_Buffer}()
    _check(LibEGrabber.euBuffer_createFEur_NewBufferData(nbd.ref[], out), "Buffer.create")
    obj = Buffer(out, grabber, nbd, false)
    finalizer(obj) do o
        LibEGrabber.euBuffer_destroy(o.ref[])
    end
    return obj
end

"""Rebind a Buffer to a new NewBufferData (zero allocations)."""
function grab!(buffer::Buffer, grabber::EGrabber; timeout::UInt64=LibEGrabber.GENTL_INFINITE)
    pop!(grabber, buffer.nbd, timeout=timeout)
    LibEGrabber.euBuffer_destroy(buffer.ref[])
    _check(LibEGrabber.euBuffer_createFEur_NewBufferData(buffer.nbd.ref[], buffer.ref), "Buffer.rebind")
    buffer.grabber = grabber
    buffer.pushed = false
    return buffer
end

function push!(buffer::Buffer)
    buffer.pushed && return buffer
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
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_INT8
        out = Ref{Int8}()
        _check(LibEGrabber.euBuffer_getInfoAi8FEurEGBaseBIC(buffer.ref[], buffer.grabber.handle, Cint(cmd), out), "buffer.getInfoInt8")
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
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_UINT8
        out = Ref{UInt8}()
        _check(LibEGrabber.euBuffer_getInfoAu8FEurEGBaseBIC(buffer.ref[], buffer.grabber.handle, Cint(cmd), out), "buffer.getInfoUInt8")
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

"""View of buffer info with direct fields (no allocations)."""
mutable struct BufferInfoView
    ref::Base.RefValue{LibEGrabber.cBufferInfo_s}
    info_ref::Base.RefValue{LibEGrabber.Eur_BufferInfo}
end

function BufferInfoView()
    return BufferInfoView(Ref{LibEGrabber.cBufferInfo_s}(), Ref{LibEGrabber.Eur_BufferInfo}())
end

function buffer_info!(view::BufferInfoView, buffer::Buffer)
    _check(LibEGrabber.euBuffer_getInfoFEurEGBase(buffer.ref[], buffer.grabber.handle, view.info_ref), "Buffer.info")
    _check(LibEGrabber.eufrom_box_Eur_BufferInfoFcBufferInfo_p(view.info_ref[], view.ref), "BufferInfo.unbox")
    LibEGrabber.euBufferInfo_destroy(view.info_ref[])
    return view
end

buffer_ptr(view::BufferInfoView) = view.ref[].base

buffer_size(view::BufferInfoView) = view.ref[].size

struct BufferInfo
    data::LibEGrabber.cBufferInfo_s
end

function buffer_info(buffer::Buffer)
    view = BufferInfoView()
    buffer_info!(view, buffer)
    return BufferInfo(view.ref[])
end

buffer_ptr(info::BufferInfo) = info.data.base
buffer_size(info::BufferInfo) = info.data.size

function buffer_pixel_format(info::BufferInfo)
    return unsafe_string(info.data.pixelFormat, info.data.pixelFormatSize)
end

function buffer_pixel_format(view::BufferInfoView)
    return unsafe_string(view.ref[].pixelFormat, view.ref[].pixelFormatSize)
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
    finalizer(obj) do o
        LibEGrabber.euIoToolboxData_destroy(o.handle)
    end
    return obj
end

function _wrap_cic_data(handle::LibEGrabber.Eur_CicData)
    ptr = Ref{Ptr{LibEGrabber.Euresys_CicData_s}}()
    _check(LibEGrabber.euCicDataACicData(handle, ptr), "CicData")
    data = unsafe_load(ptr[])
    obj = CicData(handle, data)
    finalizer(obj) do o
        LibEGrabber.euCicData_destroy(o.handle)
    end
    return obj
end

function _wrap_datastream_data(handle::LibEGrabber.Eur_DataStreamData)
    ptr = Ref{Ptr{LibEGrabber.Euresys_DataStreamData_s}}()
    _check(LibEGrabber.euDataStreamDataADataStreamData(handle, ptr), "DataStreamData")
    data = unsafe_load(ptr[])
    obj = DataStreamData(handle, data)
    finalizer(obj) do o
        LibEGrabber.euDataStreamData_destroy(o.handle)
    end
    return obj
end

function _wrap_cxp_interface_data(handle::LibEGrabber.Eur_CxpInterfaceData)
    ptr = Ref{Ptr{LibEGrabber.Euresys_CxpInterfaceData_s}}()
    _check(LibEGrabber.euCxpInterfaceDataACxpInterfaceData(handle, ptr), "CxpInterfaceData")
    data = unsafe_load(ptr[])
    obj = CxpInterfaceData(handle, data)
    finalizer(obj) do o
        LibEGrabber.euCxpInterfaceData_destroy(o.handle)
    end
    return obj
end

function _wrap_device_error_data(handle::LibEGrabber.Eur_DeviceErrorData)
    ptr = Ref{Ptr{LibEGrabber.Euresys_DeviceErrorData_s}}()
    _check(LibEGrabber.euDeviceErrorDataADeviceErrorData(handle, ptr), "DeviceErrorData")
    data = unsafe_load(ptr[])
    obj = DeviceErrorData(handle, data)
    finalizer(obj) do o
        LibEGrabber.euDeviceErrorData_destroy(o.handle)
    end
    return obj
end

function _wrap_cxp_device_data(handle::LibEGrabber.Eur_CxpDeviceData)
    ptr = Ref{Ptr{LibEGrabber.Euresys_CxpDeviceData_s}}()
    _check(LibEGrabber.euCxpDeviceDataACxpDeviceData(handle, ptr), "CxpDeviceData")
    data = unsafe_load(ptr[])
    obj = CxpDeviceData(handle, data)
    finalizer(obj) do o
        LibEGrabber.euCxpDeviceData_destroy(o.handle)
    end
    return obj
end

function _wrap_remote_device_data(handle::LibEGrabber.Eur_RemoteDeviceData)
    ptr = Ref{Ptr{LibEGrabber.Euresys_RemoteDeviceData_s}}()
    _check(LibEGrabber.euRemoteDeviceDataARemoteDeviceData(handle, ptr), "RemoteDeviceData")
    data = unsafe_load(ptr[])
    obj = RemoteDeviceData(handle, data)
    finalizer(obj) do o
        LibEGrabber.euRemoteDeviceData_destroy(o.handle)
    end
    return obj
end

function _event_symbol(event)
    if event isa Symbol
        return event
    elseif event isa AbstractString
        return Symbol(event)
    elseif event isa DataType
        return Symbol(nameof(event))
    end
    throw(ArgumentError("unsupported event type"))
end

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

function _newbuffer_event_cb(::LibEGrabber.Eur_EGrabberBase, handle::LibEGrabber.Eur_NewBufferData, ctx::Ptr{Cvoid})
    _dispatch_event(ctx, :NewBufferData, handle)
end

function _iotoolbox_event_cb(::LibEGrabber.Eur_EGrabberBase, handle::LibEGrabber.Eur_IoToolboxData, ctx::Ptr{Cvoid})
    _dispatch_event(ctx, :IoToolboxData, handle)
end

function _cic_event_cb(::LibEGrabber.Eur_EGrabberBase, handle::LibEGrabber.Eur_CicData, ctx::Ptr{Cvoid})
    _dispatch_event(ctx, :CicData, handle)
end

function _datastream_event_cb(::LibEGrabber.Eur_EGrabberBase, handle::LibEGrabber.Eur_DataStreamData, ctx::Ptr{Cvoid})
    _dispatch_event(ctx, :DataStreamData, handle)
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

const _NEWBUFFER_CB = @cfunction(_newbuffer_event_cb, Cvoid, (LibEGrabber.Eur_EGrabberBase, LibEGrabber.Eur_NewBufferData, Ptr{Cvoid}))
const _IOTOOLBOX_CB = @cfunction(_iotoolbox_event_cb, Cvoid, (LibEGrabber.Eur_EGrabberBase, LibEGrabber.Eur_IoToolboxData, Ptr{Cvoid}))
const _CIC_CB = @cfunction(_cic_event_cb, Cvoid, (LibEGrabber.Eur_EGrabberBase, LibEGrabber.Eur_CicData, Ptr{Cvoid}))
const _DATASTREAM_CB = @cfunction(_datastream_event_cb, Cvoid, (LibEGrabber.Eur_EGrabberBase, LibEGrabber.Eur_DataStreamData, Ptr{Cvoid}))
const _CXPINTERFACE_CB = @cfunction(_cxpinterface_event_cb, Cvoid, (LibEGrabber.Eur_EGrabberBase, LibEGrabber.Eur_CxpInterfaceData, Ptr{Cvoid}))
const _DEVICEERROR_CB = @cfunction(_deviceerror_event_cb, Cvoid, (LibEGrabber.Eur_EGrabberBase, LibEGrabber.Eur_DeviceErrorData, Ptr{Cvoid}))
const _CXPDEVICE_CB = @cfunction(_cxpdevice_event_cb, Cvoid, (LibEGrabber.Eur_EGrabberBase, LibEGrabber.Eur_CxpDeviceData, Ptr{Cvoid}))
const _REMOTEDEVICE_CB = @cfunction(_remotedevice_event_cb, Cvoid, (LibEGrabber.Eur_EGrabberBase, LibEGrabber.Eur_RemoteDeviceData, Ptr{Cvoid}))

const _EVENT_CALLBACK_PTRS = Dict{Symbol, Ptr{Cvoid}}(
    :NewBufferData => _NEWBUFFER_CB,
    :IoToolboxData => _IOTOOLBOX_CB,
    :CicData => _CIC_CB,
    :DataStreamData => _DATASTREAM_CB,
    :CxpInterfaceData => _CXPINTERFACE_CB,
    :DeviceErrorData => _DEVICEERROR_CB,
    :CxpDeviceData => _CXPDEVICE_CB,
    :RemoteDeviceData => _REMOTEDEVICE_CB,
)

function register_callback(grabber::EGrabber, event, callback::Union{Nothing,Function}=nothing; context=nothing)
    sym = _event_symbol(event)
    ctx_ptr = callback === nothing ? C_NULL : pointer_from_objref(grabber)
    cb_ptr = callback === nothing ? C_NULL : _EVENT_CALLBACK_PTRS[sym]
    if callback === nothing
        delete!(grabber.contexts, sym)
    else
        grabber.contexts[sym] = (callback, context)
    end
    if sym === :NewBufferData
        _check(LibEGrabber.euEGCOD_setNewBufferEventCallbackF_NBECallbackvp(grabber.handle, cb_ptr, ctx_ptr), "setNewBufferEventCallback")
    elseif sym === :IoToolboxData
        _check(LibEGrabber.euEGCOD_setIoToolboxEventCallbackF_ITECallbackvp(grabber.handle, cb_ptr, ctx_ptr), "setIoToolboxEventCallback")
    elseif sym === :CicData
        _check(LibEGrabber.euEGCOD_setCicEventCallbackF_CECallbackvp(grabber.handle, cb_ptr, ctx_ptr), "setCicEventCallback")
    elseif sym === :DataStreamData
        _check(LibEGrabber.euEGCOD_setDataStreamEventCallbackF_DSECallbackvp(grabber.handle, cb_ptr, ctx_ptr), "setDataStreamEventCallback")
    elseif sym === :CxpInterfaceData
        _check(LibEGrabber.euEGCOD_setCxpInterfaceEventCallbackF_CIECallbackvp(grabber.handle, cb_ptr, ctx_ptr), "setCxpInterfaceEventCallback")
    elseif sym === :DeviceErrorData
        _check(LibEGrabber.euEGCOD_setDeviceErrorEventCallbackF_DEECallbackvp(grabber.handle, cb_ptr, ctx_ptr), "setDeviceErrorEventCallback")
    elseif sym === :CxpDeviceData
        _check(LibEGrabber.euEGCOD_setCxpDeviceEventCallbackF_CDECallbackvp(grabber.handle, cb_ptr, ctx_ptr), "setCxpDeviceEventCallback")
    elseif sym === :RemoteDeviceData
        _check(LibEGrabber.euEGCOD_setRemoteDeviceEventCallbackF_RDECallbackvp(grabber.handle, cb_ptr, ctx_ptr), "setRemoteDeviceEventCallback")
    else
        throw(ArgumentError("unknown event $(sym)"))
    end
    return nothing
end

function enable_event(grabber::EGrabber, event::Union{Symbol,AbstractString,DataType}=:All)
    sym = _event_symbol(event)
    if sym === :All
        _check(LibEGrabber.euEGCOD_enableEventWAll(grabber.handle), "enableEventAll")
    elseif sym === :NewBufferData
        _check(LibEGrabber.euEGCOD_enableEventWNewBufferData(grabber.handle), "enableEventNewBufferData")
    elseif sym === :IoToolboxData
        _check(LibEGrabber.euEGCOD_enableEventWIoToolboxData(grabber.handle), "enableEventIoToolboxData")
    elseif sym === :CicData
        _check(LibEGrabber.euEGCOD_enableEventWCicData(grabber.handle), "enableEventCicData")
    elseif sym === :DataStreamData
        _check(LibEGrabber.euEGCOD_enableEventWDataStreamData(grabber.handle), "enableEventDataStreamData")
    elseif sym === :CxpInterfaceData
        _check(LibEGrabber.euEGCOD_enableEventWCxpInterfaceData(grabber.handle), "enableEventCxpInterfaceData")
    elseif sym === :DeviceErrorData
        _check(LibEGrabber.euEGCOD_enableEventWDeviceErrorData(grabber.handle), "enableEventDeviceErrorData")
    elseif sym === :CxpDeviceData
        _check(LibEGrabber.euEGCOD_enableEventWCxpDeviceData(grabber.handle), "enableEventCxpDeviceData")
    elseif sym === :RemoteDeviceData
        _check(LibEGrabber.euEGCOD_enableEventWRemoteDeviceData(grabber.handle), "enableEventRemoteDeviceData")
    else
        throw(ArgumentError("unknown event $(sym)"))
    end
    return nothing
end

function disable_event(grabber::EGrabber, event::Union{Symbol,AbstractString,DataType}=:All)
    sym = _event_symbol(event)
    if sym === :All
        _check(LibEGrabber.euEGCOD_disableEventWAll(grabber.handle), "disableEventAll")
    elseif sym === :NewBufferData
        _check(LibEGrabber.euEGCOD_disableEventWNewBufferData(grabber.handle), "disableEventNewBufferData")
    elseif sym === :IoToolboxData
        _check(LibEGrabber.euEGCOD_disableEventWIoToolboxData(grabber.handle), "disableEventIoToolboxData")
    elseif sym === :CicData
        _check(LibEGrabber.euEGCOD_disableEventWCicData(grabber.handle), "disableEventCicData")
    elseif sym === :DataStreamData
        _check(LibEGrabber.euEGCOD_disableEventWDataStreamData(grabber.handle), "disableEventDataStreamData")
    elseif sym === :CxpInterfaceData
        _check(LibEGrabber.euEGCOD_disableEventWCxpInterfaceData(grabber.handle), "disableEventCxpInterfaceData")
    elseif sym === :DeviceErrorData
        _check(LibEGrabber.euEGCOD_disableEventWDeviceErrorData(grabber.handle), "disableEventDeviceErrorData")
    elseif sym === :CxpDeviceData
        _check(LibEGrabber.euEGCOD_disableEventWCxpDeviceData(grabber.handle), "disableEventCxpDeviceData")
    elseif sym === :RemoteDeviceData
        _check(LibEGrabber.euEGCOD_disableEventWRemoteDeviceData(grabber.handle), "disableEventRemoteDeviceData")
    else
        throw(ArgumentError("unknown event $(sym)"))
    end
    return nothing
end

function flush_event(grabber::EGrabber, event::Union{Symbol,AbstractString,DataType}=:All)
    sym = _event_symbol(event)
    if sym === :All
        _check(LibEGrabber.euEGCOD_flushEventWAll(grabber.handle), "flushEventAll")
    elseif sym === :NewBufferData
        _check(LibEGrabber.euEGCOD_flushEventWNewBufferData(grabber.handle), "flushEventNewBufferData")
    elseif sym === :IoToolboxData
        _check(LibEGrabber.euEGCOD_flushEventWIoToolboxData(grabber.handle), "flushEventIoToolboxData")
    elseif sym === :CicData
        _check(LibEGrabber.euEGCOD_flushEventWCicData(grabber.handle), "flushEventCicData")
    elseif sym === :DataStreamData
        _check(LibEGrabber.euEGCOD_flushEventWDataStreamData(grabber.handle), "flushEventDataStreamData")
    elseif sym === :CxpInterfaceData
        _check(LibEGrabber.euEGCOD_flushEventWCxpInterfaceData(grabber.handle), "flushEventCxpInterfaceData")
    elseif sym === :DeviceErrorData
        _check(LibEGrabber.euEGCOD_flushEventWDeviceErrorData(grabber.handle), "flushEventDeviceErrorData")
    elseif sym === :CxpDeviceData
        _check(LibEGrabber.euEGCOD_flushEventWCxpDeviceData(grabber.handle), "flushEventCxpDeviceData")
    elseif sym === :RemoteDeviceData
        _check(LibEGrabber.euEGCOD_flushEventWRemoteDeviceData(grabber.handle), "flushEventRemoteDeviceData")
    else
        throw(ArgumentError("unknown event $(sym)"))
    end
    return nothing
end

function process_event(grabber::EGrabber; events::Union{Symbol,AbstractString,DataType,Vector{Any}}=:Any, timeout::UInt64=LibEGrabber.GENTL_INFINITE)
    list = events isa Vector ? events : [events]
    if any(ev -> _event_symbol(ev) == :Any, list)
        pending = Ref{Csize_t}()
        _check(LibEGrabber.euEGCOD_processEventWAnyFu64(grabber.handle, timeout, pending), "processEventAny")
        _raise_callback_failure(grabber)
        return Int(pending[])
    end
    filter = _events_to_filter(list)
    pending = Ref{Csize_t}()
    _check(LibEGrabber.euEGCOD_processEventFilterFsu64(grabber.handle, filter, timeout, pending), "processEventFilter")
    _raise_callback_failure(grabber)
    return Int(pending[])
end

function cancel_event(grabber::EGrabber; events::Union{Symbol,AbstractString,DataType,Vector{Any}}=:Any)
    list = events isa Vector ? events : [events]
    if any(ev -> _event_symbol(ev) == :Any, list)
        _check(LibEGrabber.euEGCOD_cancelEventWAny(grabber.handle), "cancelEventAny")
        return nothing
    end
    filter = _events_to_filter(list)
    _check(LibEGrabber.euEGCOD_cancelEventFilterFs(grabber.handle, filter), "cancelEventFilter")
    return nothing
end

function get_pending_event_count(grabber::EGrabber; events::Union{Symbol,AbstractString,DataType,Vector{Any}}=:Any)
    list = events isa Vector ? events : [events]
    if any(ev -> _event_symbol(ev) == :Any, list)
        count = Ref{Csize_t}()
        _check(LibEGrabber.euEGCOD_getPendingEventCountWAny(grabber.handle, count), "pendingEventCountAny")
        return Int(count[])
    end
    filter = _events_to_filter(list)
    count = Ref{Csize_t}()
    _check(LibEGrabber.euEGCOD_getPendingEventCountFilterFs(grabber.handle, filter, count), "pendingEventCountFilter")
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

function pop_one_of(grabber::EGrabber; events::Union{Symbol,AbstractString,DataType,Vector{Any}}=:Any, timeout::UInt64=LibEGrabber.GENTL_INFINITE)
    list = events isa Vector ? events : [events]
    if any(ev -> _event_symbol(ev) == :Any, list)
        list = _EVENT_ORDER
    end
    filter = _events_to_filter(collect(list))
    oneof = Ref{LibEGrabber.Eur_OneOfAll}()
    _check(LibEGrabber.euEurOOA_create(oneof), "OneOfAll.create")
    try
        position = Ref{Cint}()
        pending = Ref{Csize_t}()
        _check(LibEGrabber.euEGCOD_popEventFilterFsu64EurOOAi_p(grabber.handle, filter, timeout, oneof[], position, pending), "popEventFilter")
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
