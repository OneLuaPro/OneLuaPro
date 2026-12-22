# ------------------------------------------------------------------------------
# luacom
#set(LUACOM_VER "origin/master")
set(LUACOM_VER "v1.4.1-119-gca4d26a")
ExternalProject_Add(luacom
  PREFIX ${PROJECT_NAME}/luacom
  GIT_REPOSITORY https://github.com/OneLuaPro/luacom.git
  GIT_TAG ${LUACOM_VER}
  GIT_PROGRESS FALSE
  SOURCE_SUBDIR "build"
  CMAKE_ARGS
  "-DLUA_HINTS=${ONELUAPRO_BUILDROOT}"
  "-DCMAKE_INSTALL_PREFIX=${ONELUAPRO_PREFIX}"
  "-G${CMAKE_GENERATOR}"
  "-DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}"
  "-DCMAKE_CXX_COMPILER=${CMAKE_CXX_COMPILER}"
  "-DCMAKE_MSVC_RUNTIME_LIBRARY=${CMAKE_MSVC_RUNTIME_LIBRARY}"
  "-DCMAKE_C_FLAGS=${SUPERBUILD_C_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_CXX_FLAGS=${SUPERBUILD_CXX_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_SHARED_LINKER_FLAGS=${SUPERBUILD_SHARED_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  ${GENERATOR_ARGS}
)
add_dependencies(luacom lua)
# Package registration
olp_package(LuaCOM VERSION ${LUACOM_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Process Communication & Automation"
  URL https://github.com/OneLuaPro/luacom
  REQUIRE luacom
  DESCRIPTION "Windows COM automation")
olp_doc(LuaCOM PATH luacom/luacom.html
  LABEL "Component Object Model (COM) Bindings")
