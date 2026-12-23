# ------------------------------------------------------------------------------
# luasocket
#set(LUASOCKET_VER "origin/master")
set(LUASOCKET_VER "v3.1.0-105-ge07418c")
ExternalProject_Add(luasocket
  PREFIX ${PROJECT_NAME}/luasocket
  GIT_REPOSITORY https://github.com/OneLuaPro/luasocket.git
  GIT_TAG ${LUASOCKET_VER}
  GIT_PROGRESS FALSE
  CMAKE_ARGS
  "-DLUA_HINTS=${ONELUAPRO_BUILDROOT}"
  "-DCMAKE_INSTALL_PREFIX=${ONELUAPRO_PREFIX}"
  "-G${CMAKE_GENERATOR}"
  "-DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}"
  "-DCMAKE_MSVC_RUNTIME_LIBRARY=${CMAKE_MSVC_RUNTIME_LIBRARY}"
  "-DCMAKE_C_FLAGS=${SUPERBUILD_C_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_EXE_LINKER_FLAGS=${SUPERBUILD_EXE_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_SHARED_LINKER_FLAGS=${SUPERBUILD_SHARED_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_STATIC_LINKER_FLAGS=${SUPERBUILD_STATIC_LINKER_FLAGS}"
  ${GENERATOR_ARGS}
)
add_dependencies(luasocket lua)
# Package registration
olp_package(luasocket VERSION ${LUASOCKET_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Networking & Security"
  URL https://github.com/OneLuaPro/luasocket
  REQUIRE socket socket.http socket.ftp socket.smtp socket.url ltn12 mime
  DESCRIPTION "TCP, UDP and HTTP networking")
olp_doc(luasocket PATH luasocket/index.html
  LABEL "Network Support (TCP/UDP/HTTP)")
