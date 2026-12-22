# ------------------------------------------------------------------------------
# Lua bindings for Savitzky-Golay-Filter
# luaSGF
#set(LUASGF_VER "origin/master")
set(LUASGF_VER "v2.0.1")
ExternalProject_Add(luaSGF
  PREFIX ${PROJECT_NAME}/luaSGF
  GIT_REPOSITORY https://github.com/OneLuaPro/luaSGF.git
  GIT_TAG ${LUASGF_VER}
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
add_dependencies(luaSGF lua Savitzky-Golay-Filter ldoc)
# Package registration
olp_package(luaSGF VERSION ${LUASGF_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Data Processing & Formats"
  URL https://github.com/OneLuaPro/luaSGF
  REQUIRE luaSGF
  DESCRIPTION "Savitzky-Golay smoothing filter")
olp_doc(luaSGF PATH luaSGF/topics/readme.md.html
  LABEL "Savitzky-Golay Signal Filter")
