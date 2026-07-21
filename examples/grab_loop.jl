using EGrabber

EGenTL() do gentl
    EGrabberDiscovery(gentl) do discovery
        discover!(discovery)
        isempty(discovery.egrabbers) && error("no grabbers detected")

        info = first(discovery.egrabbers)
        try
            Grabber(info) do grabber
                buffers = realloc_buffers(grabber, 3)
                try
                    start!(grabber)
                    try
                        Buffer(grabber) do buffer
                            view = BufferInfoView()
                            for frame in 1:5
                                frame == 1 || grab!(buffer, grabber)
                                buffer_info!(view, buffer; copy_pixel_format=false)
                                println("buffer bytes: ", buffer_size(view))
                                push!(buffer)
                            end
                        end
                    finally
                        stop!(grabber)
                    end
                finally
                    close(buffers)
                end
            end
        finally
            close(info)
        end
    end
end
