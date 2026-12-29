# ------------------------------------------------------------------------------
# luautf8
#set(LUA_UTF8_VER "origin/master")
set(LUA_UTF8_VER "0.3.0-175-gc0e7bb1")
ExternalProject_Add(luautf8
  PREFIX ${PROJECT_NAME}/luautf8
  GIT_REPOSITORY https://github.com/OneLuaPro/luautf8.git
  GIT_TAG ${LUA_UTF8_VER}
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
add_dependencies(luautf8 lua)
# Package registration
olp_package(lua-utf8 VERSION ${LUA_UTF8_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Core & Language"
  URL https://github.com/OneLuaPro/luautf8
  REQUIRE lua-utf8
  DESCRIPTION "UTF-8 support")
olp_doc(lua-utf8 PATH lua-utf8/lua-utf8.html
  LABEL "UTF-8 Support for Lua")

