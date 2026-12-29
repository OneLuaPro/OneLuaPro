# ------------------------------------------------------------------------------
# mediator_lua
#set(MEDIATOR_VER "origin/master")
set(MEDIATOR_VER "v1.1.2-0-11-gc35e943")
ExternalProject_Add(mediator_lua
  PREFIX ${PROJECT_NAME}/mediator_lua
  GIT_REPOSITORY https://github.com/OneLuaPro/mediator_lua.git
  GIT_TAG ${MEDIATOR_VER}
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
add_dependencies(mediator_lua lua)
# Package registration
olp_package(mediator VERSION ${MEDIATOR_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Software Engineering & Testing"
  URL https://github.com/OneLuaPro/mediator_lua
  REQUIRE mediator
  DESCRIPTION "Publish/subscribe event mediator")
olp_doc(mediator PATH mediator/mediator.html
  LABEL "Publisher/Subscriber Event Aggregator")
