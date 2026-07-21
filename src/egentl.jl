export ImageConvertInput, ImageConvertOutput, ImageConvertROI, ImageSaveToDiskParams
export image_convert_roi
export gc_get_info, image_get_pixel_format, image_get_pixel_format_value
export image_get_bytes_per_pixel, image_get_bits_per_pixel
export image_prepare_buffers, image_trim_buffers, image_convert, image_save_to_disk

const ImageConvertROI = LibEGrabber.ImageConvertROI
const ImageSaveToDiskParams = LibEGrabber.ImageSaveToDiskParams

mutable struct ImageConvertInput
    value::LibEGrabber.ImageConvertInput
    format::String
    owner::Any
    buffer_size_ref::Union{Nothing,Base.RefValue{Csize_t}}
    line_pitch_ref::Union{Nothing,Base.RefValue{Csize_t}}
end

_pixel_pointer_and_owner(pixels::AbstractArray) = (pointer(pixels), pixels)
_pixel_pointer_and_owner(pixels) = (pixels, nothing)

function ImageConvertInput(width::Integer, height::Integer, pixels, format::AbstractString; buffer_size::Union{Nothing,Integer}=nothing, line_pitch::Union{Nothing,Integer}=nothing)
    buffer_ref = buffer_size === nothing ? nothing : Ref{Csize_t}(Csize_t(buffer_size))
    line_ref = line_pitch === nothing ? nothing : Ref{Csize_t}(Csize_t(line_pitch))
    buffer_ptr = buffer_ref === nothing ? Ptr{Csize_t}(C_NULL) : Base.unsafe_convert(Ptr{Csize_t}, buffer_ref)
    line_ptr = line_ref === nothing ? Ptr{Csize_t}(C_NULL) : Base.unsafe_convert(Ptr{Csize_t}, line_ref)
    fmt = String(format)
    pixel_ptr, owner = _pixel_pointer_and_owner(pixels)
    input = GC.@preserve fmt owner begin
        image_convert_input(
            width,
            height,
            pixel_ptr,
            Base.unsafe_convert(Cstring, fmt);
            buffer_size=buffer_ptr,
            line_pitch=line_ptr,
        )
    end
    return ImageConvertInput(input, fmt, owner, buffer_ref, line_ref)
end

mutable struct ImageConvertOutput
    value::LibEGrabber.ImageConvertOutput
    format::String
    owner::Any
    size_ref::Union{Nothing,Base.RefValue{Csize_t}}
end

function ImageConvertOutput(width::Integer, height::Integer, pixels, format::AbstractString, config::Integer, operation::Integer; quality::Integer=0, size::Union{Nothing,Integer}=nothing)
    size_ref = size === nothing ? nothing : Ref{Csize_t}(Csize_t(size))
    size_ptr = size_ref === nothing ? Ptr{Csize_t}(C_NULL) : Base.unsafe_convert(Ptr{Csize_t}, size_ref)
    fmt = String(format)
    pixel_ptr, owner = _pixel_pointer_and_owner(pixels)
    output = GC.@preserve fmt owner begin
        image_convert_output(
            width,
            height,
            pixel_ptr,
            Base.unsafe_convert(Cstring, fmt),
            config,
            operation;
            quality=quality,
            size_ptr=size_ptr,
        )
    end
    return ImageConvertOutput(output, fmt, owner, size_ref)
end

function image_convert_roi(; width::Integer=0, height::Integer=0, in_offset_x::Integer=0, in_offset_y::Integer=0, out_offset_x::Integer=0, out_offset_y::Integer=0)
    roi = LibEGrabber.ImageConvertROI()
    roi.width = Cint(width)
    roi.height = Cint(height)
    roi.inOffsetX = Cint(in_offset_x)
    roi.inOffsetY = Cint(in_offset_y)
    roi.outOffsetX = Cint(out_offset_x)
    roi.outOffsetY = Cint(out_offset_y)
    return roi
end

function ImageSaveToDiskParams(; config::Integer, quality::Integer=0)
    return LibEGrabber.ImageSaveToDiskParams(Cint(config), Cint(quality), (0, 0, 0, 0))
end

function _info_command_datatype(info::LibEGrabber.Eur_InfoCommandInfo)
    cinfo = Ref{LibEGrabber.cInfoCommandInfo_s}()
    _check(LibEGrabber.eufrom_box_EurCINFOFcInfoCommandInfo_p(info, cinfo), "InfoCommandInfo")
    return Int32(cinfo[].dataType)
end

function _gc_get_info_string(egentl::EGenTL, cmd)
    return _with_std_string() do str
        _check(LibEGrabber.euEGenTL_gcGetInfoASsFTIC(egentl.handle, Cint(cmd), str), "gcGetInfo string")
        _std_string_to_julia(str)
    end
end

function _gc_get_info_stringlist(egentl::EGenTL, cmd)
    return _with_vector_std_string() do vec
        _check(LibEGrabber.euEGenTL_gcGetInfoASv_std_stringFTIC(egentl.handle, Cint(cmd), vec), "gcGetInfo stringlist")
        _vector_std_string_to_julia(vec)
    end
end

function _gc_get_info_buffer(egentl::EGenTL, cmd)
    return _with_vector_char() do vec
        _check(LibEGrabber.euEGenTL_gcGetInfoASvcFTIC(egentl.handle, Cint(cmd), vec), "gcGetInfo buffer")
        _vector_char_to_julia(vec)
    end
end

function gc_get_info(egentl::EGenTL, cmd::Integer, info_datatype::Union{Nothing,Integer}=nothing)
    if info_datatype === nothing
        box = Ref{LibEGrabber.Eur_InfoCommandInfo}()
        _check(LibEGrabber.euEGenTL_gcGetInfoA_CINFOFTIC(egentl.handle, Cint(cmd), box), "gcGetInfo info")
        dt = _info_command_datatype(box[])
        LibEGrabber.euEurCINFO_destroy(box[])
        info_datatype = dt
    end
    if info_datatype == LibEGrabber.INFO_DATATYPE_STRING
        return _gc_get_info_string(egentl, cmd)
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_STRINGLIST
        return _gc_get_info_stringlist(egentl, cmd)
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_BUFFER
        return _gc_get_info_buffer(egentl, cmd)
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_BOOL8
        out = Ref{LibEGrabber.bool8_t}()
        _check(LibEGrabber.euEGenTL_gcGetInfoAb8FTIC(egentl.handle, Cint(cmd), out), "gcGetInfo bool8")
        return out[] != 0
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_SIZET
        out = Ref{Csize_t}()
        _check(LibEGrabber.euEGenTL_gcGetInfoAsFTIC(egentl.handle, Cint(cmd), out), "gcGetInfo size_t")
        return Int(out[])
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_INT16
        out = Ref{Int16}()
        _check(LibEGrabber.euEGenTL_gcGetInfoAi16FTIC(egentl.handle, Cint(cmd), out), "gcGetInfo int16")
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_INT32
        out = Ref{Int32}()
        _check(LibEGrabber.euEGenTL_gcGetInfoAi32FTIC(egentl.handle, Cint(cmd), out), "gcGetInfo int32")
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_INT64
        out = Ref{Int64}()
        _check(LibEGrabber.euEGenTL_gcGetInfoAi64FTIC(egentl.handle, Cint(cmd), out), "gcGetInfo int64")
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_UINT16
        out = Ref{UInt16}()
        _check(LibEGrabber.euEGenTL_gcGetInfoAu16FTIC(egentl.handle, Cint(cmd), out), "gcGetInfo uint16")
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_UINT32
        out = Ref{UInt32}()
        _check(LibEGrabber.euEGenTL_gcGetInfoAu32FTIC(egentl.handle, Cint(cmd), out), "gcGetInfo uint32")
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_UINT64
        out = Ref{UInt64}()
        _check(LibEGrabber.euEGenTL_gcGetInfoAu64FTIC(egentl.handle, Cint(cmd), out), "gcGetInfo uint64")
        return out[]
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_FLOAT64
        out = Ref{Cdouble}()
        _check(LibEGrabber.euEGenTL_gcGetInfoAdFTIC(egentl.handle, Cint(cmd), out), "gcGetInfo float64")
        return Float64(out[])
    elseif info_datatype == LibEGrabber.INFO_DATATYPE_PTR
        out = Ref{Ptr{Cvoid}}()
        _check(LibEGrabber.euEGenTL_gcGetInfoAvptrFTIC(egentl.handle, Cint(cmd), out), "gcGetInfo ptr")
        return out[]
    end
    throw(ArgumentError("unsupported info datatype $(info_datatype)"))
end

function image_get_pixel_format(egentl::EGenTL, format::UInt64)
    return _with_std_string() do pf
        _check(LibEGrabber.euEGenTL_imageGetPixelFormatFu64(egentl.handle, format, pf), "imageGetPixelFormat")
        _std_string_to_julia(pf)
    end
end

function image_get_pixel_format_value(egentl::EGenTL, format::AbstractString)
    pfnc32 = Ref{UInt32}()
    _check(
        LibEGrabber.euEGenTL_imageGetPixelFormatValueFccpui(
            egentl.handle,
            format,
            Cuint(LibEGrabber.PIXELFORMAT_NAMESPACE_PFNC_32BIT),
            pfnc32,
        ),
        "imageGetPixelFormatValue",
    )
    return pfnc32[]
end

function image_get_bytes_per_pixel(egentl::EGenTL, format::Integer)
    return image_get_bytes_per_pixel(egentl, image_get_pixel_format(egentl, UInt64(format)))
end

function image_get_bytes_per_pixel(egentl::EGenTL, format::AbstractString)
    out = Ref{UInt32}()
    _check(LibEGrabber.euEGenTL_imageGetBytesPerPixelFccp(egentl.handle, format, out), "imageGetBytesPerPixel")
    return out[]
end

function image_get_bits_per_pixel(egentl::EGenTL, format::Integer)
    return image_get_bits_per_pixel(egentl, image_get_pixel_format(egentl, UInt64(format)))
end

function image_get_bits_per_pixel(egentl::EGenTL, format::AbstractString)
    out = Ref{UInt32}()
    _check(LibEGrabber.euEGenTL_imageGetBitsPerPixelFccp(egentl.handle, format, out), "imageGetBitsPerPixel")
    return out[]
end

function image_prepare_buffers(egentl::EGenTL, buffer_size::Integer, count::Integer)
    _check(LibEGrabber.euEGenTL_imagePrepareBuffersFss(egentl.handle, Csize_t(buffer_size), Csize_t(count)), "imagePrepareBuffers")
    return nothing
end

function image_trim_buffers(egentl::EGenTL)
    _check(LibEGrabber.euEGenTL_imageTrimBuffers(egentl.handle), "imageTrimBuffers")
    return nothing
end

function image_convert(egentl::EGenTL, input::ImageConvertInput, output::ImageConvertOutput; roi::Union{ImageConvertROI,Nothing}=nothing)
    roi_ptr = roi === nothing ? C_NULL : Ref(roi)
    _check(LibEGrabber.euEGenTL_imageConvertF_ICI_p_ICO_pImageConvertROI_p(egentl.handle, Ref(input.value), Ref(output.value), roi_ptr), "imageConvert")
    return nothing
end

function image_save_to_disk(egentl::EGenTL, input::ImageConvertInput, filepath::AbstractString; index::Union{Nothing,Integer}=nothing, params::Union{Nothing,ImageSaveToDiskParams}=nothing)
    idx = index === nothing ? -1 : Int64(index)
    if params === nothing
        _check(LibEGrabber.euEGenTL_imageSaveToDiskF_ICI_pccpi64(egentl.handle, Ref(input.value), filepath, idx), "imageSaveToDisk")
    else
        _check(LibEGrabber.euEGenTL_imageSaveToDiskF_ICI_pccpi64_ISTDP_p(egentl.handle, Ref(input.value), filepath, idx, Ref(params)), "imageSaveToDisk")
    end
    return nothing
end
