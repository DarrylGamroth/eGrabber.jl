using EGrabber

EGrabber.init_library_path!()

counts = EGrabber.discover_counts()
println("eGrabbers: ", counts.egrabbers)
println("cameras: ", counts.cameras)
