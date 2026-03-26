from libc.string cimport memcpy

cimport libzmq

from picoid.picoid cimport randstr_16


cdef class ZMQSocket:
    cdef void* _ctx
    cdef void* _socket
    cdef int _socket_type
    cdef bytes _id
    cdef object _socket_parameters

    def __cinit__(self, *args, **kwargs):
        # only null-init here — subclasses set all fields
        self._ctx = NULL
        self._socket = NULL

    cdef int _initialize(self) except -1:
        self._ctx = libzmq.zmq_ctx_new()
        if self._ctx == NULL:
            raise RuntimeError("Failed to create zmq context")

        self._socket = libzmq.zmq_socket(self._ctx, self._socket_type)
        if self._socket == NULL:
            raise RuntimeError("Failed to create zmq socket")

        cdef int zero = 0
        libzmq.zmq_setsockopt(self._socket, libzmq.ZMQ_LINGER, &zero, sizeof(zero))

        cdef bytes identity = self._id
        cdef const char* id_ptr = identity
        libzmq.zmq_setsockopt(self._socket, libzmq.ZMQ_IDENTITY, id_ptr, len(identity))
        return 0

    cdef int _close(self) except -1:
        if self._socket != NULL:
            libzmq.zmq_close(self._socket)
            self._socket = NULL
        if self._ctx != NULL:
            libzmq.zmq_ctx_destroy(self._ctx)
            self._ctx = NULL
        return 0

    cdef bytes _get_url(self):
        url = self._socket_parameters.url
        if isinstance(url, str):
            return url.encode()
        return url

    cdef int _send_multipart(self, bytes topic, bytes data) except -1:
        cdef const char* topic_ptr = topic
        cdef const char* data_ptr = data
        cdef size_t topic_len = len(topic)
        cdef size_t data_len = len(data)
        cdef libzmq.zmq_msg_t msg

        with nogil:
            libzmq.zmq_msg_init_size(&msg, topic_len)
            memcpy(libzmq.zmq_msg_data(&msg), topic_ptr, topic_len)
            libzmq.zmq_msg_send(&msg, self._socket, libzmq.ZMQ_SNDMORE)
            libzmq.zmq_msg_close(&msg)

            libzmq.zmq_msg_init_size(&msg, data_len)
            memcpy(libzmq.zmq_msg_data(&msg), data_ptr, data_len)
            libzmq.zmq_msg_send(&msg, self._socket, 0)
            libzmq.zmq_msg_close(&msg)

        return 0

    cdef list _recv_multipart(self):
        cdef libzmq.zmq_msg_t msg
        cdef list frames = []
        cdef int more = 0
        cdef size_t more_size = sizeof(more)
        cdef size_t msg_size
        cdef bytes frame

        while True:
            libzmq.zmq_msg_init(&msg)
            libzmq.zmq_msg_recv(&msg, self._socket, 0)
            msg_size = libzmq.zmq_msg_size(&msg)
            frame = (<char*>libzmq.zmq_msg_data(&msg))[:msg_size]
            frames.append(frame)
            libzmq.zmq_msg_close(&msg)
            libzmq.zmq_getsockopt(self._socket, libzmq.ZMQ_RCVMORE, &more, &more_size)
            if not more:
                break

        return frames

    async def __aenter__(self):
        raise NotImplementedError

    async def __aexit__(self, *args, **kwargs):
        self._close()

    def send_multipart(self, bytes topic, bytes data):
        self._send_multipart(topic, data)

    def recv_multipart(self):
        return self._recv_multipart()


cdef class ZMQPublisher(ZMQSocket):
    def __cinit__(self, socket_parameters, id=None):
        self._socket_type = libzmq.ZMQ_PUB
        self._socket_parameters = socket_parameters
        self._id = id or randstr_16()

    async def __aenter__(self):
        self._initialize()
        cdef bytes url = self._get_url()
        libzmq.zmq_bind(self._socket, url)
        return self


cdef class ZMQSubscriber(ZMQSocket):
    def __cinit__(self, socket_parameters, id=None):
        self._socket_type = libzmq.ZMQ_SUB
        self._socket_parameters = socket_parameters
        self._id = id or randstr_16()

    async def __aenter__(self):
        self._initialize()
        cdef bytes url = self._get_url()
        libzmq.zmq_connect(self._socket, url)
        return self

    def subscribe(self, bytes topic=b""):
        cdef const char* topic_ptr = topic
        libzmq.zmq_setsockopt(self._socket, libzmq.ZMQ_SUBSCRIBE, topic_ptr, len(topic))
        return self


cdef class ZMQRouter(ZMQSocket):
    def __cinit__(self, socket_parameters, id=None):
        self._socket_type = libzmq.ZMQ_ROUTER
        self._socket_parameters = socket_parameters
        self._id = id or randstr_16()

    async def __aenter__(self):
        self._initialize()
        cdef bytes url = self._get_url()
        libzmq.zmq_bind(self._socket, url)
        return self


cdef class ZMQDealer(ZMQSocket):
    def __cinit__(self, socket_parameters, id=None):
        self._socket_type = libzmq.ZMQ_DEALER
        self._socket_parameters = socket_parameters
        self._id = id or randstr_16()

    async def __aenter__(self):
        self._initialize()
        cdef bytes url = self._get_url()
        libzmq.zmq_connect(self._socket, url)
        return self


cdef class ZMQPush(ZMQSocket):
    def __cinit__(self, socket_parameters, id=None):
        self._socket_type = libzmq.ZMQ_PUSH
        self._socket_parameters = socket_parameters
        self._id = id or randstr_16()

    async def __aenter__(self):
        self._initialize()
        cdef bytes url = self._get_url()
        libzmq.zmq_connect(self._socket, url)
        return self


cdef class ZMQPull(ZMQSocket):
    def __cinit__(self, socket_parameters, id=None):
        self._socket_type = libzmq.ZMQ_PULL
        self._socket_parameters = socket_parameters
        self._id = id or randstr_16()

    async def __aenter__(self):
        self._initialize()
        cdef bytes url = self._get_url()
        libzmq.zmq_bind(self._socket, url)
        return self
