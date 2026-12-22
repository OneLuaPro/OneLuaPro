# ------------------------------------------------------------------------------
# lunit
#set(LUNIT_VER "origin/master")
set(LUNIT_VER "0.8.2-2-g862e0c3")
ExternalProject_Add(lunit
  PREFIX ${PROJECT_NAME}/lunit
  GIT_REPOSITORY https://github.com/OneLuaPro/lunit.git
  GIT_TAG ${LUNIT_VER}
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
add_dependencies(lunit lua)
# Package registration
olp_package(lunit VERSION ${LUNIT_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Software Engineering & Testing"
  URL https://github.com/OneLuaPro/lunit
  REQUIRE lunit
  DESCRIPTION "Unit testing")
olp_doc(lunit PATH lunit/README.html
  LABEL "Unit Testing Framework")
