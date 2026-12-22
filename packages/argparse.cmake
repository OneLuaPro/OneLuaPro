# ------------------------------------------------------------------------------
# argparse
set(ARGPARSE_VER "0.7.2-10-g5f03dcf")
ExternalProject_Add(argparse
  PREFIX ${PROJECT_NAME}/argparse
  GIT_REPOSITORY https://github.com/OneLuaPro/argparse.git
  GIT_TAG ${ARGPARSE_VER}
  GIT_PROGRESS FALSE
  CMAKE_ARGS "-DLUA_HINTS=${ONELUAPRO_BUILDROOT}"
  "-DCMAKE_INSTALL_PREFIX=${ONELUAPRO_PREFIX}"
  "-G${CMAKE_GENERATOR}"
  "-DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}"
  "-DCMAKE_MSVC_RUNTIME_LIBRARY=${CMAKE_MSVC_RUNTIME_LIBRARY}"
  "-DCMAKE_C_FLAGS=${SUPERBUILD_C_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_EXE_LINKER_FLAGS=${SUPERBUILD_EXE_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_STATIC_LINKER_FLAGS=${SUPERBUILD_STATIC_LINKER_FLAGS}"
  ${GENERATOR_ARGS}
)
add_dependencies(argparse lua)
# Package registration
olp_package(argparse VERSION ${ARGPARSE_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Development Tools"
  URL https://github.com/OneLuaPro/argparse
  REQUIRE argparse
  DESCRIPTION "Python-style command-line parser")
olp_doc(argparse PATH argparse/index.html
  LABEL "Command Line Parser")
