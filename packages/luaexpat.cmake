# ------------------------------------------------------------------------------
# luaexpat
#set(LUAEXPAT_VER "origin/master")
set(LUAEXPAT_VER "1.5.2-13-ge413d33")
ExternalProject_Add(luaexpat
  PREFIX ${PROJECT_NAME}/luaexpat
  GIT_REPOSITORY https://github.com/OneLuaPro/luaexpat.git
  GIT_TAG ${LUAEXPAT_VER}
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
add_dependencies(luaexpat lua expat)
# Package registration
olp_package(LuaExpat VERSION ${LUAEXPAT_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Data Processing & Formats"
  URL https://github.com/OneLuaPro/luaexpat
  REQUIRE lxp lxp.lom lxp.totable lxp.threat
  DESCRIPTION "XML parsing")
olp_doc(LuaExpat PATH luaexpat/luaexpat.html
  LABEL "XML Parsing")
