export EGenTL, EGrabberDiscovery, EGrabberInfo
export discover!, discovery_counts, discover_counts, get_default_cti_path
export list_egrabbers, list_interfaces, list_devices, list_streams
export egrabber_info_summary, inventory
export image_convert_input, image_convert_output

_to_bool8(value::Bool) = convert(LibEGrabber.bool8_t, value ? 1 : 0)

"""Return the default CTI path resolved by the eGrabber library."""
function get_default_cti_path()
    return _with_std_string() do str
        _check(LibEGrabber.eugetEuresysCtiPath(str), "getEuresysCtiPath")
        _std_string_to_julia(str)
    end
end

mutable struct EGenTL
    handle::LibEGrabber.Eur_EGenTL
end

"""Create an EGenTL instance. Pass a CTI path to select a producer."""
function EGenTL(; path::Union{Nothing,AbstractString}=nothing, shared::Bool=true)
    out = Ref{LibEGrabber.Eur_EGenTL}()
    if path === nothing
        _check(LibEGrabber.euEGenTL_createFb8(_to_bool8(shared), out), "EGenTL_create")
    else
        _check(LibEGrabber.euEGenTL_createFccpb8(path, _to_bool8(shared), out), "EGenTL_create")
    end
    obj = EGenTL(out[])
    finalizer(obj) do o
        LibEGrabber.euEGenTL_destroy(o.handle)
    end
    return obj
end

mutable struct EGrabberDiscovery
    handle::LibEGrabber.Eur_EGrabberDiscovery
    gentl::EGenTL
end

mutable struct EGrabberInfo
    handle::LibEGrabber.Eur_EGrabberInfo
    gentl::EGenTL
end

function _wrap_info(handle::LibEGrabber.Eur_EGrabberInfo, gentl::EGenTL)
    obj = EGrabberInfo(handle, gentl)
    finalizer(obj) do o
        LibEGrabber.euEurEGInfo_destroy(o.handle)
    end
    return obj
end

"""Create a discovery object bound to an EGenTL instance."""
function EGrabberDiscovery(gentl::EGenTL)
    out = Ref{LibEGrabber.Eur_EGrabberDiscovery}()
    _check(LibEGrabber.euEurEGDiscovery_createFEur_EGenTL(gentl.handle, out), "EGrabberDiscovery_create")
    obj = EGrabberDiscovery(out[], gentl)
    finalizer(obj) do o
        LibEGrabber.euEurEGDiscovery_destroy(o.handle)
    end
    return obj
end

"""Run discovery for eGrabbers and optionally cameras."""
function discover!(discovery::EGrabberDiscovery; find_cameras::Bool=true)
    _check(LibEGrabber.euEurEGDiscovery_discoverFb8(discovery.handle, _to_bool8(find_cameras)), "discover")
    return discovery
end

"""Return the number of eGrabbers and cameras found."""
function discovery_counts(discovery::EGrabberDiscovery)
    egrabbers = Ref{Cint}()
    cameras = Ref{Cint}()
    _check(LibEGrabber.euEurEGDiscovery_egrabberCount(discovery.handle, egrabbers), "egrabberCount")
    _check(LibEGrabber.euEurEGDiscovery_cameraCount(discovery.handle, cameras), "cameraCount")
    return (egrabbers = Int(egrabbers[]), cameras = Int(cameras[]))
end

"""Create GenTL and discovery objects and return discovery counts."""
function discover_counts(; path::Union{Nothing,AbstractString}=nothing, shared::Bool=true, find_cameras::Bool=true)
    gentl = EGenTL(path=path, shared=shared)
    discovery = EGrabberDiscovery(gentl)
    discover!(discovery, find_cameras=find_cameras)
    return discovery_counts(discovery)
end

function _get_info_string(info::EGrabberInfo, func, label::AbstractString)
    return _with_std_string() do str
        _check(func(info.handle, str), label)
        _std_string_to_julia(str)
    end
end

function _get_info_int(info::EGrabberInfo, func, label::AbstractString)
    out = Ref{Cint}()
    _check(func(info.handle, out), label)
    return Int(out[])
end

function _get_info_bool(info::EGrabberInfo, func, label::AbstractString)
    out = Ref{LibEGrabber.bool8_t}()
    _check(func(info.handle, out), label)
    return out[] != 0
end

"""Return a summary of an EGrabberInfo handle as a NamedTuple."""
function egrabber_info_summary(info::EGrabberInfo)
    return (
        interface_id = _get_info_string(info, LibEGrabber.euEurEGInfo_get_interfaceID, "info.interfaceID"),
        device_id = _get_info_string(info, LibEGrabber.euEurEGInfo_get_deviceID, "info.deviceID"),
        stream_id = _get_info_string(info, LibEGrabber.euEurEGInfo_get_streamID, "info.streamID"),
        device_model = _get_info_string(info, LibEGrabber.euEurEGInfo_get_deviceModelName, "info.deviceModelName"),
        device_user_id = _get_info_string(info, LibEGrabber.euEurEGInfo_get_deviceUserID, "info.deviceUserID"),
        device_vendor = _get_info_string(info, LibEGrabber.euEurEGInfo_get_deviceVendorName, "info.deviceVendorName"),
        device_serial = _get_info_string(info, LibEGrabber.euEurEGInfo_get_deviceSerialNumber, "info.deviceSerialNumber"),
        is_remote_available = _get_info_bool(info, LibEGrabber.euEurEGInfo_get_isRemoteAvailable, "info.isRemoteAvailable"),
        license_status = _get_info_string(info, LibEGrabber.euEurEGInfo_get_licenseStatus, "info.licenseStatus"),
    )
end

"""List eGrabbers discovered by index."""
function list_egrabbers(discovery::EGrabberDiscovery)
    count = discovery_counts(discovery).egrabbers
    infos = Vector{NamedTuple}(undef, count)
    for i in 0:(count - 1)
        out = Ref{LibEGrabber.Eur_EGrabberInfo}()
        _check(LibEGrabber.euEurEGDiscovery_egrabbersFi(discovery.handle, Cint(i), out), "discovery.egrabbers")
        info = _wrap_info(out[], discovery.gentl)
        infos[i + 1] = egrabber_info_summary(info)
    end
    return infos
end

"""List interfaces discovered by index."""
function list_interfaces(discovery::EGrabberDiscovery)
    out_count = Ref{Cint}()
    _check(LibEGrabber.euEurEGDiscovery_interfaceCount(discovery.handle, out_count), "discovery.interfaceCount")
    count = Int(out_count[])
    infos = Vector{NamedTuple}(undef, count)
    for i in 0:(count - 1)
        out = Ref{LibEGrabber.Eur_EGrabberInfo}()
        _check(LibEGrabber.euEurEGDiscovery_interfaceInfoFi(discovery.handle, Cint(i), out), "discovery.interfaceInfo")
        info = _wrap_info(out[], discovery.gentl)
        infos[i + 1] = egrabber_info_summary(info)
    end
    return infos
end

"""List devices for a given interface index."""
function list_devices(discovery::EGrabberDiscovery, interface_index::Integer)
    out_count = Ref{Cint}()
    _check(LibEGrabber.euEurEGDiscovery_deviceCountFi(discovery.handle, Cint(interface_index), out_count), "discovery.deviceCount")
    count = Int(out_count[])
    infos = Vector{NamedTuple}(undef, count)
    for i in 0:(count - 1)
        out = Ref{LibEGrabber.Eur_EGrabberInfo}()
        _check(LibEGrabber.euEurEGDiscovery_deviceInfoFii(discovery.handle, Cint(interface_index), Cint(i), out), "discovery.deviceInfo")
        info = _wrap_info(out[], discovery.gentl)
        infos[i + 1] = egrabber_info_summary(info)
    end
    return infos
end

"""List streams for a given interface and device index."""
function list_streams(discovery::EGrabberDiscovery, interface_index::Integer, device_index::Integer)
    out_count = Ref{Cint}()
    _check(LibEGrabber.euEurEGDiscovery_streamCountFii(discovery.handle, Cint(interface_index), Cint(device_index), out_count), "discovery.streamCount")
    count = Int(out_count[])
    infos = Vector{NamedTuple}(undef, count)
    for i in 0:(count - 1)
        out = Ref{LibEGrabber.Eur_EGrabberInfo}()
        _check(LibEGrabber.euEurEGDiscovery_streamInfoFiii(discovery.handle, Cint(interface_index), Cint(device_index), Cint(i), out), "discovery.streamInfo")
        info = _wrap_info(out[], discovery.gentl)
        infos[i + 1] = egrabber_info_summary(info)
    end
    return infos
end

"""Return a nested inventory of interfaces, devices, and streams."""
function inventory(; path::Union{Nothing,AbstractString}=nothing, shared::Bool=true, find_cameras::Bool=true)
    gentl = EGenTL(path=path, shared=shared)
    discovery = EGrabberDiscovery(gentl)
    discover!(discovery, find_cameras=find_cameras)
    iface_infos = list_interfaces(discovery)
    devices = Vector{Any}(undef, length(iface_infos))
    for (i, _) in enumerate(iface_infos)
        devs = list_devices(discovery, i - 1)
        streams = Vector{Any}(undef, length(devs))
        for (j, _) in enumerate(devs)
            streams[j] = list_streams(discovery, i - 1, j - 1)
        end
        devices[i] = (devices = devs, streams = streams)
    end
    return (interfaces = iface_infos, devices = devices)
end

"""Create an ImageConvertInput struct matching the IMAGE_CONVERT_INPUT_V1 macro."""
function image_convert_input(width, height, pixels, format; buffer_size::Ptr{Csize_t}=C_NULL, line_pitch::Ptr{Csize_t}=C_NULL)
    input = LibEGrabber.ImageConvertInputVersion1()
    input.width = Cint(width)
    input.height = Cint(height)
    input.pixels = pixels
    input.format = format
    input.bufferSize = buffer_size
    input.linePitch = line_pitch
    input.preserved0 = C_NULL
    input.preserved1 = C_NULL
    input.version = Cint(1)
    input.reserved0 = 0
    input.reserved1 = 0
    input.reserved2 = 0
    return input
end

"""Create an ImageConvertOutput struct matching the IMAGE_CONVERT_OUTPUT_V1 macro."""
function image_convert_output(width, height, pixels, format, config, operation; quality::Integer=0, size_ptr::Ptr{Csize_t}=C_NULL)
    output = LibEGrabber.ImageConvertOutputVersion1()
    output.width = Cint(width)
    output.height = Cint(height)
    output.pixels = pixels
    output.format = format
    output.config = Cint(config)
    output.operation = Cint(operation)
    output.version = Cint(1)
    output.quality = Cint(quality)
    output.size = size_ptr
    return output
end
