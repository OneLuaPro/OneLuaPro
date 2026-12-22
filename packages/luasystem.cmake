# ------------------------------------------------------------------------------
# luasystem
set(LUASYSTEM_VER "v0.7.1-13-g6a58a4a")
ExternalProject_Add(luasystem
  PREFIX ${PROJECT_NAME}/luasystem
  GIT_REPOSITORY https://github.com/OneLuaPro/luasystem.git
  GIT_TAG ${LUASYSTEM_VER}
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
add_dependencies(luasystem lua)
# Package registration
olp_package(luasystem VERSION ${LUASYSTEM_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Core & Language"
  URL https://github.com/OneLuaPro/luasystem
  REQUIRE system
  DESCRIPTION "Platform-independent system calls")
olp_doc(luasystem PATH luasystem/api/index.html
  LABEL "System Discovery & Time")
