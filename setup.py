from picobuild import Extension, setup, get_cython_build_dir
from Cython.Build import cythonize

ext = Extension(
    "tnet",
    sources=["src/net/net.pyx"],
    libraries=["zmq"],
    library_dirs=["/usr/lib", "/usr/local/lib"],
    include_dirs=["/usr/include"],  # where zmq.h lives
)

setup(ext_modules=cythonize([ext], language_level=3, include_path=["src/net"], build_dir=get_cython_build_dir()))
