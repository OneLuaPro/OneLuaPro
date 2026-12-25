# ------------------------------------------------------------------------------
# busted
# set(BUSTED_VER "origin/master")
set(BUSTED_VER "v2.3.0-16-g701faea")
ExternalProject_Add(busted
  PREFIX ${PROJECT_NAME}/busted
  GIT_REPOSITORY https://github.com/OneLuaPro/busted.git
  GIT_TAG ${BUSTED_VER}
  GIT_PROGRESS FALSE
  CMAKE_ARGS "-DLUA_HINTS=${ONELUAPRO_BUILDROOT}"
  "-DCMAKE_INSTALL_PREFIX=${ONELUAPRO_PREFIX}"
  "-G${CMAKE_GENERATOR}"
  "-DCMAKE_CXX_COMPILER=${CMAKE_CXX_COMPILER}"
  "-DCMAKE_MSVC_RUNTIME_LIBRARY=${CMAKE_MSVC_RUNTIME_LIBRARY}"
  "-DCMAKE_CXX_FLAGS=${SUPERBUILD_CXX_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_EXE_LINKER_FLAGS=${SUPERBUILD_EXE_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_STATIC_LINKER_FLAGS=${SUPERBUILD_STATIC_LINKER_FLAGS}"
  ${GENERATOR_ARGS}
)
add_dependencies(busted lua Penlight luassert say cliargs mediator_lua luasystem lua-term dkjson)
# Package registration
olp_package(busted VERSION ${BUSTED_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Software Engineering & Testing"
  URL https://github.com/OneLuaPro/busted
  REQUIRE busted
  DESCRIPTION "Unit testing framework")
olp_license_files(busted LICENSE logo/LICENSE.txt)
olp_doc(busted PATH busted/index.html
  LABEL "Unit Testing Framework")
