# ------------------------------------------------------------------------------
# lcomplex
#set(LCOMPLEX_VER "origin/master")
set(LCOMPLEX_VER "v1.2.1")
ExternalProject_Add(lcomplex
  PREFIX ${PROJECT_NAME}/lcomplex
  GIT_REPOSITORY https://github.com/OneLuaPro/lcomplex.git
  GIT_TAG ${LCOMPLEX_VER}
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
add_dependencies(lcomplex lua)
# Package registration
olp_package(lcomplex VERSION ${LCOMPLEX_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Data Processing & Formats"
  URL https://github.com/OneLuaPro/lcomplex
  REQUIRE lcomplex
  DESCRIPTION "Complex numbers")
olp_doc(lcomplex PATH lcomplex/lcomplex.html
  LABEL "Complex Number Arithmetic")
