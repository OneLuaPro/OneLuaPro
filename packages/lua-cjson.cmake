# ------------------------------------------------------------------------------
# lua-cjson
#set(LUA_CJSON_VER "origin/master")
set(LUA_CJSON_VER "2.1.0.19-14-gcc07b69")
ExternalProject_Add(lua-cjson
  PREFIX ${PROJECT_NAME}/lua-cjson
  GIT_REPOSITORY https://github.com/OneLuaPro/lua-cjson.git
  GIT_TAG ${LUA_CJSON_VER}
  GIT_PROGRESS FALSE
  CMAKE_ARGS "-DLUA_HINTS=${ONELUAPRO_BUILDROOT}"
  "-DCMAKE_INSTALL_PREFIX=${ONELUAPRO_PREFIX}"
  "-DUSE_INTERNAL_FPCONV=ON"
  "-DMULTIPLE_THREADS=OFF"
  "-G${CMAKE_GENERATOR}"
  "-DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}"
  "-DCMAKE_MSVC_RUNTIME_LIBRARY=${CMAKE_MSVC_RUNTIME_LIBRARY}"
  "-DCMAKE_C_FLAGS=${SUPERBUILD_C_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_EXE_LINKER_FLAGS=${SUPERBUILD_EXE_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_SHARED_LINKER_FLAGS=${SUPERBUILD_SHARED_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  ${GENERATOR_ARGS}
)
add_dependencies(lua-cjson lua)
# Package registration
olp_package(lua-cjson VERSION ${LUA_CJSON_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Data Processing & Formats"
  URL https://github.com/OneLuaPro/lua-cjson
  REQUIRE cjson cjson.safe
  DESCRIPTION "Fast JSON encoding and decoding")
olp_doc(lua-cjson PATH lua-cjson/lua-cjson-manual.html
  LABEL "High-Performance JSON Parser")
olp_doc(lua-cjson PATH lua-cjson/lua-cjson-manual-extras.html
  LABEL "High-Performance JSON Parser (Extras)")
