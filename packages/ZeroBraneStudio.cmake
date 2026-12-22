# ------------------------------------------------------------------------------
# ZeroBraneStudio
set(ZEROBRANESTUDIO_VER "2.01-15-g24fc4fbf")
ExternalProject_Add(ZeroBraneStudio
  PREFIX ${PROJECT_NAME}/ZeroBraneStudio
  GIT_REPOSITORY https://github.com/OneLuaPro/ZeroBraneStudio.git
  # GIT_TAG "origin/master"
  GIT_TAG ${ZEROBRANESTUDIO_VER}
  GIT_PROGRESS FALSE
  CMAKE_ARGS "-DLUA_HINTS=${ONELUAPRO_BUILDROOT}"
  "-DCMAKE_INSTALL_PREFIX=${ONELUAPRO_PREFIX}"
  "-G${CMAKE_GENERATOR}"
  "-DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}"
  "-DCMAKE_CXX_COMPILER=${CMAKE_CXX_COMPILER}"
  "-DCMAKE_MSVC_RUNTIME_LIBRARY=${CMAKE_MSVC_RUNTIME_LIBRARY}"
  "-DCMAKE_C_FLAGS=${SUPERBUILD_C_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_CXX_FLAGS=${SUPERBUILD_CXX_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_EXE_LINKER_FLAGS=${SUPERBUILD_EXE_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_STATIC_LINKER_FLAGS=${SUPERBUILD_STATIC_LINKER_FLAGS}"
  ${GENERATOR_ARGS}
)
add_dependencies(ZeroBraneStudio lua wxLua)
# Package registration
olp_package(ZeroBraneStudio VERSION ${ZEROBRANESTUDIO_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Development Tools"
  TITLE "ZeroBrane Studio"
  URL https://github.com/OneLuaPro/ZeroBraneStudio
  REQUIRE NONE
  DESCRIPTION "Lightweight Lua IDE with debugger")
olp_license_files(ZeroBraneStudio LICENSE zbstudio/res/*/LICENSE)
