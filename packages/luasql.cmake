# ------------------------------------------------------------------------------
# luasql - forked from lunarmodules for OneLuaPro
# set(LUASQL_VER "origin/master")
set(LUASQL_VER "2.8.1-221-g60620fc")
ExternalProject_Add(luasql
  PREFIX ${PROJECT_NAME}/luasql
  GIT_REPOSITORY https://github.com/OneLuaPro/luasql.git
  GIT_TAG ${LUASQL_VER}
  GIT_SHALLOW TRUE
  GIT_PROGRESS FALSE
  CMAKE_ARGS "-DLUA_HINTS=${ONELUAPRO_BUILDROOT}"
  "-DCMAKE_INSTALL_PREFIX=${ONELUAPRO_PREFIX}"
  "-DORACLE_INCLUDE_DIR=${INSTANTCLIENT_SDK_ROOT}/include"
  "-DORACLE_LIBRARY=${INSTANTCLIENT_SDK_ROOT}/lib/msvc/oci.lib"
  "-G${CMAKE_GENERATOR}"
  "-DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}"
  "-DCMAKE_MSVC_RUNTIME_LIBRARY=${CMAKE_MSVC_RUNTIME_LIBRARY}"
  "-DCMAKE_C_FLAGS=${SUPERBUILD_C_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_EXE_LINKER_FLAGS=${SUPERBUILD_EXE_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_SHARED_LINKER_FLAGS=${SUPERBUILD_SHARED_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  ${GENERATOR_ARGS}
)
add_dependencies(luasql lua sqlean mariadb-connector-c postgres-connector-c duckdb firebird luacom instantclient-sdk ldoc)
# Package registration. DUCKDB_EXTENSIONS is set in duckdb.cmake
list(JOIN DUCKDB_EXTENSIONS "`, `" LUASQL_DUCKDB_EXTENSIONS)
olp_package(luasql VERSION ${LUASQL_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Database Interfaces"
  URL https://github.com/OneLuaPro/luasql
  REQUIRE "luasql.<driver>"
  DESCRIPTION "ODBC, ADO, Oracle, MySQL/MariaDB,"
    "PostgreSQL, SQLite, DuckDB, Firebird"
  NOTE "The DuckDB driver of luasql has these DuckDB extensions built in, so they work without Internet access: `${LUASQL_DUCKDB_EXTENSIONS}`.")
olp_license_files(luasql LICENSE AUTHORS)
olp_doc(luasql PATH luasql/manual/01-introduction.md.html
  LABEL "Database Access for Lua")
