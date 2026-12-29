# ------------------------------------------------------------------------------
# cliargs
set(CLIARGS_VER "v3.0.2-16-g3aee2ec")
ExternalProject_Add(cliargs
  PREFIX ${PROJECT_NAME}/cliargs
  GIT_REPOSITORY https://github.com/OneLuaPro/lua_cliargs.git
  GIT_TAG ${CLIARGS_VER}
  GIT_PROGRESS FALSE
  CMAKE_ARGS "-DLUA_HINTS=${ONELUAPRO_BUILDROOT}"
  "-DCMAKE_INSTALL_PREFIX=${ONELUAPRO_PREFIX}"
  "-G${CMAKE_GENERATOR}"
  ${GENERATOR_ARGS}
)
add_dependencies(cliargs lua)
# Package registration
olp_package(cliargs VERSION ${CLIARGS_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Development Tools"
  URL https://github.com/OneLuaPro/lua_cliargs
  REQUIRE cliargs
  DESCRIPTION "Command-line argument parsing")
olp_doc(cliargs PATH cliargs/cliargs.html
  LABEL "Command-Line Argument Parsing")
