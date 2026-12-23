# ------------------------------------------------------------------------------
# librs232
#set(LIBRS232_VER "origin/master")
set(LIBRS232_VER "v1.0.6-0")
ExternalProject_Add(librs232
  PREFIX ${PROJECT_NAME}/librs232
  GIT_REPOSITORY https://github.com/OneLuaPro/librs232.git
  GIT_TAG ${LIBRS232_VER}
  GIT_PROGRESS FALSE
  CMAKE_ARGS "-DLUA_HINTS=${ONELUAPRO_BUILDROOT}"
  "-DCMAKE_INSTALL_PREFIX=${ONELUAPRO_PREFIX}"
  "-G${CMAKE_GENERATOR}"
  "-DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}"
  "-DCMAKE_MSVC_RUNTIME_LIBRARY=${CMAKE_MSVC_RUNTIME_LIBRARY}"
  "-DCMAKE_C_FLAGS=${SUPERBUILD_C_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_EXE_LINKER_FLAGS=${SUPERBUILD_EXE_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_SHARED_LINKER_FLAGS=${SUPERBUILD_SHARED_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  ${GENERATOR_ARGS}
)
add_dependencies(librs232 lua)
# Package registration
olp_package(librs232 VERSION ${LIBRS232_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Hardware & System Interfaces"
  URL https://github.com/OneLuaPro/librs232
  REQUIRE rs232
  DESCRIPTION "Serial ports (RS-232)")
olp_doc(librs232 PATH librs232/librs232.html
  LABEL "Serial Communication (RS-232)")
