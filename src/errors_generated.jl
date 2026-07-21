# Auto-generated from egrabber/generated/errors.py
# Do not edit manually.

struct NotInitializedException <: EGrabberError
    message::String
    gc_err::Int32
end

struct NotImplementedException <: EGrabberError
    message::String
    gc_err::Int32
end

struct ResourceInUseException <: EGrabberError
    message::String
    gc_err::Int32
end

struct AccessDeniedException <: EGrabberError
    message::String
    gc_err::Int32
end

struct InvalidHandleException <: EGrabberError
    message::String
    gc_err::Int32
end

struct InvalidIdException <: EGrabberError
    message::String
    gc_err::Int32
end

struct NoDataException <: EGrabberError
    message::String
    gc_err::Int32
end

struct InvalidParameterException <: EGrabberError
    message::String
    gc_err::Int32
end

struct IoException <: EGrabberError
    message::String
    gc_err::Int32
end

struct TimeoutException <: EGrabberError
    message::String
    gc_err::Int32
end

struct AbortException <: EGrabberError
    message::String
    gc_err::Int32
end

struct InvalidBufferException <: EGrabberError
    message::String
    gc_err::Int32
end

struct NotAvailableException <: EGrabberError
    message::String
    gc_err::Int32
end

struct InvalidAddressException <: EGrabberError
    message::String
    gc_err::Int32
end

struct BufferTooSmallException <: EGrabberError
    message::String
    gc_err::Int32
end

struct InvalidIndexException <: EGrabberError
    message::String
    gc_err::Int32
end

struct ParsingChunkDataException <: EGrabberError
    message::String
    gc_err::Int32
end

struct InvalidValueException <: EGrabberError
    message::String
    gc_err::Int32
end

struct ResourceExhaustedException <: EGrabberError
    message::String
    gc_err::Int32
end

struct OutOfMemoryException <: EGrabberError
    message::String
    gc_err::Int32
end

struct BusyException <: EGrabberError
    message::String
    gc_err::Int32
end

struct AmbiguousException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomIdException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomMultipleHandlesException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomDanglingHandlesException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomLostHandleException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomLockError <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomSilentError <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomLibpathError <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomDriverNotAvailableException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomDriverIoError <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomRevokeErrorFollowingAnnounceError <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomStdException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomAlignmentError <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomWaitFailedException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomWaitInterruptedException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomCannotCreateNotifierException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomNotifierError <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomLoadingError <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomSymbolNotFoundException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomStringTooLongException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomDatatypeMismatchException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomTooManyGenapiContextsException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomIncorrectOemSafetyKeyException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomOpaqueNetworkException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomGenapiFeatureNotFoundException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomInvalidBufferAddressException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomAssertFailedException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomNetworkConfigurationError <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomRdmaIncompatibleProtocolException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomRdmaIncompatibleVersionException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomRdmaConnectionInvalidException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomRdmaDeviceRemovedException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomBufferSizeTooLargeException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomRdmaConnectionRefusedException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomRdmaConnectionAbortedException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomRdmaConnectionCanceledException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomInvalidConfigException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomGendcSizeTooSmallException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomGendcInvalidOffsetException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomRdmaCommunicationError <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomRdmaBadLayoutTableException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomRdmaStaleLayoutTableException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomGenapiError <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomImageError <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomImageSaveError <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomImageSaveTooLargeError <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomLicenseManagerError <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomNoLicenseException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomClErrException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomClReceiverNotReadyException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomRecorderError <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomIoctlBaseException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomIoctlPciWriteConfigFailedException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomIoctlPciReadConfigFailedException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomIoctlDsCreateNoDmaEngineException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomIoctlDsCreateNoIrqHandlerException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomIoctlDsRegisterEventFailedException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomIoctlDsGetInfoFailedException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomIoctlDsOpenFailedException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomIoctlDsStartFailedException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomIoctlDsStopFailedException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomIoctlDevGetInfoFailedException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomIoctlDevGetUrlInfoFailedException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomIoctlCxpConnectionWriteFailedException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomIoctlCxpConnectionReadFailedException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomIoctlCxpMasterConnectionNotFoundException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomIoctlCxpHostLibraryCmdFailedException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomIoctlBufferAnnounceFailedException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomIoctlStopTimeoutException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomIoctlI2cFailedException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomIoctlBankSelectInconsistencyException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomIoctlOnboardMemoryReadError <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomIoctlOnboardMemoryWriteError <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomIoctlFfcWriteError <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomIoctlSerialRegisterEventFailedException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomGevBaseException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomOsRdmaBaseException <: EGrabberError
    message::String
    gc_err::Int32
end

struct CustomGencpBaseException <: EGrabberError
    message::String
    gc_err::Int32
end

const _GENTL_ERROR_TYPE_MAP = Dict{Int32, DataType}(
    GC_ERR_NOT_INITIALIZED => NotInitializedException,
    GC_ERR_NOT_IMPLEMENTED => NotImplementedException,
    GC_ERR_RESOURCE_IN_USE => ResourceInUseException,
    GC_ERR_ACCESS_DENIED => AccessDeniedException,
    GC_ERR_INVALID_HANDLE => InvalidHandleException,
    GC_ERR_INVALID_ID => InvalidIdException,
    GC_ERR_NO_DATA => NoDataException,
    GC_ERR_INVALID_PARAMETER => InvalidParameterException,
    GC_ERR_IO => IoException,
    GC_ERR_TIMEOUT => TimeoutException,
    GC_ERR_ABORT => AbortException,
    GC_ERR_INVALID_BUFFER => InvalidBufferException,
    GC_ERR_NOT_AVAILABLE => NotAvailableException,
    GC_ERR_INVALID_ADDRESS => InvalidAddressException,
    GC_ERR_BUFFER_TOO_SMALL => BufferTooSmallException,
    GC_ERR_INVALID_INDEX => InvalidIndexException,
    GC_ERR_PARSING_CHUNK_DATA => ParsingChunkDataException,
    GC_ERR_INVALID_VALUE => InvalidValueException,
    GC_ERR_RESOURCE_EXHAUSTED => ResourceExhaustedException,
    GC_ERR_OUT_OF_MEMORY => OutOfMemoryException,
    GC_ERR_BUSY => BusyException,
    GC_ERR_AMBIGUOUS => AmbiguousException,
    GC_ERR_CUSTOM_ID => CustomIdException,
    GC_ERR_CUSTOM_MULTIPLE_HANDLES => CustomMultipleHandlesException,
    GC_ERR_CUSTOM_DANGLING_HANDLES => CustomDanglingHandlesException,
    GC_ERR_CUSTOM_LOST_HANDLE => CustomLostHandleException,
    GC_ERR_CUSTOM_LOCK_ERROR => CustomLockError,
    GC_ERR_CUSTOM_SILENT_ERROR => CustomSilentError,
    GC_ERR_CUSTOM_LIBPATH_ERROR => CustomLibpathError,
    GC_ERR_CUSTOM_DRIVER_NOT_AVAILABLE => CustomDriverNotAvailableException,
    GC_ERR_CUSTOM_DRIVER_IO_ERROR => CustomDriverIoError,
    GC_ERR_CUSTOM_REVOKE_ERROR_FOLLOWING_ANNOUNCE_ERROR => CustomRevokeErrorFollowingAnnounceError,
    GC_ERR_CUSTOM_STD_EXCEPTION => CustomStdException,
    GC_ERR_CUSTOM_ALIGNMENT_ERROR => CustomAlignmentError,
    GC_ERR_CUSTOM_WAIT_FAILED => CustomWaitFailedException,
    GC_ERR_CUSTOM_WAIT_INTERRUPTED => CustomWaitInterruptedException,
    GC_ERR_CUSTOM_CANNOT_CREATE_NOTIFIER => CustomCannotCreateNotifierException,
    GC_ERR_CUSTOM_NOTIFIER_ERROR => CustomNotifierError,
    GC_ERR_CUSTOM_LOADING_ERROR => CustomLoadingError,
    GC_ERR_CUSTOM_SYMBOL_NOT_FOUND => CustomSymbolNotFoundException,
    GC_ERR_CUSTOM_STRING_TOO_LONG => CustomStringTooLongException,
    GC_ERR_CUSTOM_DATATYPE_MISMATCH => CustomDatatypeMismatchException,
    GC_ERR_CUSTOM_TOO_MANY_GENAPI_CONTEXTS => CustomTooManyGenapiContextsException,
    GC_ERR_CUSTOM_INCORRECT_OEM_SAFETY_KEY => CustomIncorrectOemSafetyKeyException,
    GC_ERR_CUSTOM_OPAQUE_NETWORK => CustomOpaqueNetworkException,
    GC_ERR_CUSTOM_GENAPI_FEATURE_NOT_FOUND => CustomGenapiFeatureNotFoundException,
    GC_ERR_CUSTOM_INVALID_BUFFER_ADDRESS => CustomInvalidBufferAddressException,
    GC_ERR_CUSTOM_ASSERT_FAILED => CustomAssertFailedException,
    GC_ERR_CUSTOM_NETWORK_CONFIGURATION_ERROR => CustomNetworkConfigurationError,
    GC_ERR_CUSTOM_RDMA_INCOMPATIBLE_PROTOCOL => CustomRdmaIncompatibleProtocolException,
    GC_ERR_CUSTOM_RDMA_INCOMPATIBLE_VERSION => CustomRdmaIncompatibleVersionException,
    GC_ERR_CUSTOM_RDMA_CONNECTION_INVALID => CustomRdmaConnectionInvalidException,
    GC_ERR_CUSTOM_RDMA_DEVICE_REMOVED => CustomRdmaDeviceRemovedException,
    GC_ERR_CUSTOM_BUFFER_SIZE_TOO_LARGE => CustomBufferSizeTooLargeException,
    GC_ERR_CUSTOM_RDMA_CONNECTION_REFUSED => CustomRdmaConnectionRefusedException,
    GC_ERR_CUSTOM_RDMA_CONNECTION_ABORTED => CustomRdmaConnectionAbortedException,
    GC_ERR_CUSTOM_RDMA_CONNECTION_CANCELED => CustomRdmaConnectionCanceledException,
    GC_ERR_CUSTOM_INVALID_CONFIG => CustomInvalidConfigException,
    GC_ERR_CUSTOM_GENDC_SIZE_TOO_SMALL => CustomGendcSizeTooSmallException,
    GC_ERR_CUSTOM_GENDC_INVALID_OFFSET => CustomGendcInvalidOffsetException,
    GC_ERR_CUSTOM_RDMA_COMMUNICATION_ERROR => CustomRdmaCommunicationError,
    GC_ERR_CUSTOM_RDMA_BAD_LAYOUT_TABLE => CustomRdmaBadLayoutTableException,
    GC_ERR_CUSTOM_RDMA_STALE_LAYOUT_TABLE => CustomRdmaStaleLayoutTableException,
    GC_ERR_CUSTOM_GENAPI_ERROR => CustomGenapiError,
    GC_ERR_CUSTOM_IMAGE_ERROR => CustomImageError,
    GC_ERR_CUSTOM_IMAGE_SAVE_ERROR => CustomImageSaveError,
    GC_ERR_CUSTOM_IMAGE_SAVE_TOO_LARGE_ERROR => CustomImageSaveTooLargeError,
    GC_ERR_CUSTOM_LICENSE_MANAGER_ERROR => CustomLicenseManagerError,
    GC_ERR_CUSTOM_NO_LICENSE => CustomNoLicenseException,
    GC_ERR_CUSTOM_CL_ERR => CustomClErrException,
    GC_ERR_CUSTOM_CL_RECEIVER_NOT_READY => CustomClReceiverNotReadyException,
    GC_ERR_CUSTOM_RECORDER_ERROR => CustomRecorderError,
    GC_ERR_CUSTOM_IOCTL_BASE => CustomIoctlBaseException,
    GC_ERR_CUSTOM_IOCTL_PCI_WRITE_CONFIG_FAILED => CustomIoctlPciWriteConfigFailedException,
    GC_ERR_CUSTOM_IOCTL_PCI_READ_CONFIG_FAILED => CustomIoctlPciReadConfigFailedException,
    GC_ERR_CUSTOM_IOCTL_DS_CREATE_NO_DMA_ENGINE => CustomIoctlDsCreateNoDmaEngineException,
    GC_ERR_CUSTOM_IOCTL_DS_CREATE_NO_IRQ_HANDLER => CustomIoctlDsCreateNoIrqHandlerException,
    GC_ERR_CUSTOM_IOCTL_DS_REGISTER_EVENT_FAILED => CustomIoctlDsRegisterEventFailedException,
    GC_ERR_CUSTOM_IOCTL_DS_GET_INFO_FAILED => CustomIoctlDsGetInfoFailedException,
    GC_ERR_CUSTOM_IOCTL_DS_OPEN_FAILED => CustomIoctlDsOpenFailedException,
    GC_ERR_CUSTOM_IOCTL_DS_START_FAILED => CustomIoctlDsStartFailedException,
    GC_ERR_CUSTOM_IOCTL_DS_STOP_FAILED => CustomIoctlDsStopFailedException,
    GC_ERR_CUSTOM_IOCTL_DEV_GET_INFO_FAILED => CustomIoctlDevGetInfoFailedException,
    GC_ERR_CUSTOM_IOCTL_DEV_GET_URL_INFO_FAILED => CustomIoctlDevGetUrlInfoFailedException,
    GC_ERR_CUSTOM_IOCTL_CXP_CONNECTION_WRITE_FAILED => CustomIoctlCxpConnectionWriteFailedException,
    GC_ERR_CUSTOM_IOCTL_CXP_CONNECTION_READ_FAILED => CustomIoctlCxpConnectionReadFailedException,
    GC_ERR_CUSTOM_IOCTL_CXP_MASTER_CONNECTION_NOT_FOUND => CustomIoctlCxpMasterConnectionNotFoundException,
    GC_ERR_CUSTOM_IOCTL_CXP_HOST_LIBRARY_CMD_FAILED => CustomIoctlCxpHostLibraryCmdFailedException,
    GC_ERR_CUSTOM_IOCTL_BUFFER_ANNOUNCE_FAILED => CustomIoctlBufferAnnounceFailedException,
    GC_ERR_CUSTOM_IOCTL_STOP_TIMEOUT => CustomIoctlStopTimeoutException,
    GC_ERR_CUSTOM_IOCTL_I2C_FAILED => CustomIoctlI2cFailedException,
    GC_ERR_CUSTOM_IOCTL_BANK_SELECT_INCONSISTENCY => CustomIoctlBankSelectInconsistencyException,
    GC_ERR_CUSTOM_IOCTL_ONBOARD_MEMORY_READ_ERROR => CustomIoctlOnboardMemoryReadError,
    GC_ERR_CUSTOM_IOCTL_ONBOARD_MEMORY_WRITE_ERROR => CustomIoctlOnboardMemoryWriteError,
    GC_ERR_CUSTOM_IOCTL_FFC_WRITE_ERROR => CustomIoctlFfcWriteError,
    GC_ERR_CUSTOM_IOCTL_SERIAL_REGISTER_EVENT_FAILED => CustomIoctlSerialRegisterEventFailedException,
    GC_ERR_CUSTOM_GEV_BASE => CustomGevBaseException,
    GC_ERR_CUSTOM_OS_RDMA_BASE => CustomOsRdmaBaseException,
    GC_ERR_CUSTOM_GENCP_BASE => CustomGencpBaseException,
)
