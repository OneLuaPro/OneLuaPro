# ------------------------------------------------------------------------------
# luazipfile
#set(LUAZIPFILE_VER "origin/master")
set(LUAZIPFILE_VER "v1.0.0")
ExternalProject_Add(luazipfile
  PREFIX ${PROJECT_NAME}/luazipfile
  GIT_REPOSITORY https://github.com/OneLuaPro/luazipfile.git
  GIT_TAG ${LUAZIPFILE_VER}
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
add_dependencies(luazipfile lua minizip-ng zlib-ng)
# Package registration
olp_package(luazipfile VERSION ${LUAZIPFILE_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Data Processing & Formats"
  URL https://github.com/OneLuaPro/luazipfile
  REQUIRE luazipfile
  DESCRIPTION "ZIP archives")
olp_doc(luazipfile PATH luazipfile/luazipfile.html
  LABEL "ZIP Archives")
