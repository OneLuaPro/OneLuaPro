# ------------------------------------------------------------------------------
# luv
#set(LUV_VER "origin/master")
set(LUV_VER "1.53.0-1-35-gb08dd9a")
ExternalProject_Add(luv
  PREFIX ${PROJECT_NAME}/luv
  GIT_REPOSITORY https://github.com/OneLuaPro/luv.git
  GIT_TAG ${LUV_VER}
  GIT_PROGRESS FALSE
  CMAKE_ARGS
  "-DUSE_ONELUAPRO=ON" 
  "-DLUA_HINTS=${ONELUAPRO_BUILDROOT}"
  "-DCMAKE_INSTALL_PREFIX=${ONELUAPRO_PREFIX}"
  "-G${CMAKE_GENERATOR}"
  "-DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}"
  "-DCMAKE_MSVC_RUNTIME_LIBRARY=${CMAKE_MSVC_RUNTIME_LIBRARY}"
  "-DCMAKE_C_FLAGS=${SUPERBUILD_C_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_EXE_LINKER_FLAGS=${SUPERBUILD_EXE_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_SHARED_LINKER_FLAGS=${SUPERBUILD_SHARED_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  ${GENERATOR_ARGS}
)
add_dependencies(luv lua libuv)
# Package registration
olp_package(luv VERSION ${LUV_VER}
  KIND COMPONENT LICENSE Apache-2.0
  CATEGORY "Hardware & System Interfaces"
  URL https://github.com/OneLuaPro/luv
  REQUIRE luv
  DESCRIPTION "Asynchronous I/O with libuv")
olp_license_files(luv LICENSE.txt deps/lua-compat-5.3/LICENSE)
olp_doc(luv PATH luv/docs.html
  LABEL "Asynchronous I/O (libuv)")
