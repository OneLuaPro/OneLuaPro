# ------------------------------------------------------------------------------
# postgres-connector-c
set(POSTGRES_CONNECTOR_C_VER "v18.7")
ExternalProject_Add(postgres-connector-c
  PREFIX ${PROJECT_NAME}/postgres-connector-c
  GIT_REPOSITORY https://github.com/OneLuaPro/postgres-connector-c.git
  GIT_TAG ${POSTGRES_CONNECTOR_C_VER}
  GIT_SHALLOW TRUE
  GIT_PROGRESS FALSE
  CMAKE_ARGS
  "-DCMAKE_INSTALL_PREFIX=${ONELUAPRO_BUILDROOT}"
  "-DBUILDROOT=${ONELUAPRO_BUILDROOT}"
  "-DPOSTGRES_PATCH=${CMAKE_CURRENT_SOURCE_DIR}/packages/postgres-connector-c.patch"
  "-G${CMAKE_GENERATOR}"
  "-DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}"
  "-DCMAKE_MSVC_RUNTIME_LIBRARY=${CMAKE_MSVC_RUNTIME_LIBRARY}"
  "-DCMAKE_C_FLAGS=${EXTRA_POSTGRES_DEFS} ${SUPERBUILD_C_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_EXE_LINKER_FLAGS=${SUPERBUILD_EXE_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_STATIC_LINKER_FLAGS=${SUPERBUILD_STATIC_LINKER_FLAGS}"
  "-DCMAKE_SHARED_LINKER_FLAGS=${SUPERBUILD_SHARED_LINKER_FLAGS} ${LUA_IPO_OPTS}"
  ${GENERATOR_ARGS}
)
add_dependencies(postgres-connector-c libressl)
# Package registration
olp_package(postgres-connector-c VERSION ${POSTGRES_CONNECTOR_C_VER}
  KIND DEPENDENCY LICENSE PostgreSQL
  TITLE "PostgreSQL client"
  URL https://github.com/OneLuaPro/postgres-connector-c
  DESCRIPTION "PostgreSQL client library (libpq)")
# licenses/PostgreSQL.txt: notices of third-party code that are only in the
# headers of the source files. Compare them after an update of PostgreSQL.
olp_license_files(postgres-connector-c
  <BINARY_DIR>/_deps/postgres_source-src/COPYRIGHT
  "${CMAKE_CURRENT_SOURCE_DIR}/packages/licenses/PostgreSQL.txt")
