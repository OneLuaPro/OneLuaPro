# ------------------------------------------------------------------------------
# inifile
# set(INIFILE_VER "origin/develop")
set(INIFILE_VER "v1.1-4-gdf8553c")
ExternalProject_Add(inifile
  PREFIX ${PROJECT_NAME}/inifile
  GIT_REPOSITORY https://github.com/OneLuaPro/inifile.git
  GIT_TAG ${INIFILE_VER}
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
add_dependencies(inifile lua)
# Package registration
olp_package(inifile VERSION ${INIFILE_VER}
  KIND COMPONENT LICENSE BSD-2-Clause-Views
  CATEGORY "Data Processing & Formats"
  URL https://github.com/OneLuaPro/inifile
  REQUIRE inifile
  DESCRIPTION "INI file parser")
olp_doc(inifile PATH inifile/inifile.html
  LABEL "INI Configuration Parser")
