# ------------------------------------------------------------------------------
# Lua-cURLv3
#set(LUA_CURLV3_VER "origin/master")
set(LUA_CURLV3_VER "v0.3.13-10-gbb00065")
ExternalProject_Add(Lua-cURLv3
  PREFIX ${PROJECT_NAME}/Lua-cURLv3
  GIT_REPOSITORY https://github.com/OneLuaPro/Lua-cURLv3.git
  GIT_TAG ${LUA_CURLV3_VER}
  GIT_SHALLOW TRUE
  GIT_PROGRESS FALSE
  CMAKE_ARGS
  "-DLUA_HINTS=${ONELUAPRO_BUILDROOT}"
  "-DCMAKE_INSTALL_PREFIX=${ONELUAPRO_PREFIX}"
  "-DONELUAPRO=ON"
  "-G${CMAKE_GENERATOR}"
  "-DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}"
  "-DCMAKE_MSVC_RUNTIME_LIBRARY=${CMAKE_MSVC_RUNTIME_LIBRARY}"
  "-DCMAKE_C_FLAGS=${SUPERBUILD_C_FLAGS}"	# no SUPERBUILD_IPO_OPTS here
  "-DCMAKE_EXE_LINKER_FLAGS=${SUPERBUILD_EXE_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_SHARED_LINKER_FLAGS=${SUPERBUILD_SHARED_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  ${GENERATOR_ARGS}
)
add_dependencies(Lua-cURLv3 lua curl ldoc)
# Package registration
olp_package(Lua-cURLv3 VERSION ${LUA_CURLV3_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Networking & Security"
  URL https://github.com/OneLuaPro/Lua-cURLv3
  REQUIRE cURL
  DESCRIPTION "HTTP(S), FTP and more with libcurl")
olp_doc(Lua-cURLv3 PATH Lua-cURLv3/doc/manual/readme.md.html
  LABEL "Client-side URL transfer library (cURL)")
