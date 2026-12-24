# ------------------------------------------------------------------------------
# distro
# set(DISTRO_VER "origin/master")
set(DISTRO_VER "v2.1.1")
ExternalProject_Add(distro
  PREFIX ${PROJECT_NAME}/distro
  GIT_REPOSITORY https://github.com/OneLuaPro/distro.git
  GIT_TAG ${DISTRO_VER}
  GIT_PROGRESS FALSE
  CMAKE_ARGS
  "-DLUA_HINTS=${ONELUAPRO_BUILDROOT}"
  "-DCMAKE_INSTALL_PREFIX=${ONELUAPRO_PREFIX}"
  "-DONELUAPRO_VERSION=${ONELUAPRO_VERSION}"
  "-DONELUAPRO_CANDIDATE=${ONELUAPRO_CANDIDATE}"
  "-G${CMAKE_GENERATOR}"
  "-DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}"
  "-DCMAKE_CXX_COMPILER=${CMAKE_CXX_COMPILER}"
  "-DCMAKE_MSVC_RUNTIME_LIBRARY=${CMAKE_MSVC_RUNTIME_LIBRARY}"
  "-DCMAKE_C_FLAGS=${SUPERBUILD_C_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_CXX_FLAGS=${SUPERBUILD_CXX_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_EXE_LINKER_FLAGS=${SUPERBUILD_EXE_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_SHARED_LINKER_FLAGS=${SUPERBUILD_SHARED_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_STATIC_LINKER_FLAGS=${SUPERBUILD_STATIC_LINKER_FLAGS}"
  ${GENERATOR_ARGS}
)
add_dependencies(distro lua wxLua)
# Package registration
olp_package(distro VERSION ${DISTRO_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Maintenance & System"
  URL https://github.com/OneLuaPro/distro
  REQUIRE distro
  DESCRIPTION "Distribution info and integrity check")
olp_license_files(distro LICENSE DistroCheck/assets/LICENSE.txt)
olp_doc(distro PATH distro/README.html
  LABEL "Distribution Management Module")
olp_doc(distro PATH distro/README.html
  LABEL "Distribution Integrity Checker" NAME DistroCheck)
