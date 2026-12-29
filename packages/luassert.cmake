# ------------------------------------------------------------------------------
# luassert
#set(LUASSERT_VER "origin/master")
set(LUASSERT_VER "v1.9.0-21-gd3639e5")
ExternalProject_Add(luassert
  PREFIX ${PROJECT_NAME}/luassert
  GIT_REPOSITORY https://github.com/OneLuaPro/luassert.git
  GIT_TAG ${LUASSERT_VER}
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
add_dependencies(luassert lua say)
# Package registration
olp_package(luassert VERSION ${LUASSERT_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Software Engineering & Testing"
  URL https://github.com/OneLuaPro/luassert
  REQUIRE luassert
  DESCRIPTION "Assertions for tests")
olp_doc(luassert PATH luassert/luassert.html
  LABEL "Assertion Library for Testing")
