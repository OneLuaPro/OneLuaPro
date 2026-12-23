# ------------------------------------------------------------------------------
# luafilesystem
#set(LUAFILESYSTEM_VER "origin/master")
set(LUAFILESYSTEM_VER "v1_9_0-25-gd89eec2")
ExternalProject_Add(luafilesystem
  PREFIX ${PROJECT_NAME}/luafilesystem
  GIT_REPOSITORY https://github.com/OneLuaPro/luafilesystem.git
  GIT_TAG ${LUAFILESYSTEM_VER}
  GIT_SHALLOW TRUE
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
add_dependencies(luafilesystem lua)
# Package registration
olp_package(LuaFileSystem VERSION ${LUAFILESYSTEM_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Hardware & System Interfaces"
  URL https://github.com/OneLuaPro/luafilesystem
  REQUIRE lfs
  DESCRIPTION "Directories and file attributes")
olp_doc(LuaFileSystem PATH luafilesystem/index.html
  LABEL "File System Operations")
