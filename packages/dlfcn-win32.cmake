# ------------------------------------------------------------------------------
# dlfcn-win32
# Build prerequisite for lua-ffi only, not included in OLP distribution
set(DLFCN_WIN32_VER "v1.4.2-19-g614073d")
ExternalProject_Add(dlfcn-win32
  PREFIX ${PROJECT_NAME}/dlfcn-win32
  GIT_REPOSITORY https://github.com/OneLuaPro/dlfcn-win32.git
  # GIT_TAG "origin/master"
  GIT_TAG ${DLFCN_WIN32_VER}
  GIT_PROGRESS FALSE
  CMAKE_ARGS "-DCMAKE_INSTALL_PREFIX=${ONELUAPRO_BUILDROOT}"
  "-DBUILD_SHARED_LIBS=OFF"
  "-G${CMAKE_GENERATOR}"
  "-DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}"
  "-DCMAKE_MSVC_RUNTIME_LIBRARY=${CMAKE_MSVC_RUNTIME_LIBRARY}"
  "-DCMAKE_C_FLAGS=${SUPERBUILD_C_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_EXE_LINKER_FLAGS=${SUPERBUILD_EXE_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_STATIC_LINKER_FLAGS=${SUPERBUILD_STATIC_LINKER_FLAGS}"
  "-DCMAKE_SHARED_LINKER_FLAGS=${SUPERBUILD_SHARED_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  ${GENERATOR_ARGS}
)
# Package registration
olp_package(dlfcn-win32 VERSION ${DLFCN_WIN32_VER}
  KIND DEPENDENCY LICENSE MIT
  URL https://github.com/OneLuaPro/dlfcn-win32
  DESCRIPTION "`dlopen()` for Windows")
