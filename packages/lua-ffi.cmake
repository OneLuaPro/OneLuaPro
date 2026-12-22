# ------------------------------------------------------------------------------
# lua-ffi
#set(LUA_FFI_VER "origin/main")
set(LUA_FFI_VER "v1.3.0-27-g5a97f18")
ExternalProject_Add(lua-ffi
  PREFIX ${PROJECT_NAME}/lua-ffi
  GIT_REPOSITORY https://github.com/OneLuaPro/lua-ffi.git
  GIT_TAG ${LUA_FFI_VER}
  GIT_PROGRESS FALSE
  CMAKE_ARGS "-DLUA_HINTS=${ONELUAPRO_BUILDROOT}"
  "-DCMAKE_INSTALL_PREFIX=${ONELUAPRO_PREFIX}"
  "-DCMAKE_PREFIX_PATH=${ONELUAPRO_BUILDROOT}"
  "-G${CMAKE_GENERATOR}"
  "-DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}"
  "-DCMAKE_MSVC_RUNTIME_LIBRARY=${CMAKE_MSVC_RUNTIME_LIBRARY}"
  "-DCMAKE_C_FLAGS=${SUPERBUILD_C_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_EXE_LINKER_FLAGS=${SUPERBUILD_EXE_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_MODULE_LINKER_FLAGS=${SUPERBUILD_SHARED_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  ${GENERATOR_ARGS}
)
add_dependencies(lua-ffi libffi winflexbison dlfcn-win32)
# Package registration
olp_package(lua-ffi VERSION ${LUA_FFI_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Hardware & System Interfaces"
  URL https://github.com/OneLuaPro/lua-ffi
  REQUIRE ffi
  DESCRIPTION "Call C functions without writing C")
olp_doc(lua-ffi PATH lua-ffi/USAGE.html
  LABEL "C Foreign Function Interface")
