# ------------------------------------------------------------------------------
# ldoc
#set(LDOC_VER "origin/master")
set(LDOC_VER "v1.5.0-30-g920c6e8")
ExternalProject_Add(ldoc
  PREFIX ${PROJECT_NAME}/ldoc
  GIT_REPOSITORY https://github.com/OneLuaPro/ldoc.git
  GIT_TAG ${LDOC_VER}
  GIT_SHALLOW TRUE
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
add_dependencies(ldoc lua Penlight luafilesystem)
# Package registration
olp_package(ldoc VERSION ${LDOC_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Development Tools"
  URL https://github.com/OneLuaPro/ldoc
  REQUIRE NONE
  DESCRIPTION "Documentation generator for Lua and C")
olp_license_files(ldoc COPYRIGHT logo/LICENSE.txt)
olp_doc(ldoc PATH ldoc/manual.html
  LABEL "Lua Documentation Generator")
