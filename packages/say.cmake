# ------------------------------------------------------------------------------
# say
#set(SAY_VER "origin/master")
set(SAY_VER "v1.4.1-8-gec0f5cf")
ExternalProject_Add(say
  PREFIX ${PROJECT_NAME}/say
  GIT_REPOSITORY https://github.com/OneLuaPro/say.git
  GIT_TAG ${SAY_VER}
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
add_dependencies(say lua)
# Package registration
olp_package(say VERSION ${SAY_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Core & Language"
  URL https://github.com/OneLuaPro/say
  REQUIRE say
  DESCRIPTION "String localization")
olp_doc(say PATH say/README.html
  LABEL "String Localization Library")
