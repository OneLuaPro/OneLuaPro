# ------------------------------------------------------------------------------
# sqlean
# set(SQLEAN_VER "origin/main")
set(SQLEAN_VER "0.28.4-20-g912ae88")
# Disable dynamic CPU dispatch for sqlean and in particular for sqlite3 by
# using SUPERBUILD_LIGHT_C_FLAGS from top-level CMake
ExternalProject_Add(sqlean
  PREFIX ${PROJECT_NAME}/sqlean
  GIT_REPOSITORY https://github.com/OneLuaPro/sqlean.git
  GIT_TAG ${SQLEAN_VER}
  GIT_SHALLOW TRUE
  GIT_PROGRESS FALSE
  CMAKE_ARGS
  "-DCMAKE_INSTALL_PREFIX=${ONELUAPRO_BUILDROOT}"
  "-G${CMAKE_GENERATOR}"
  "-DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}"
  "-DCMAKE_MSVC_RUNTIME_LIBRARY=${CMAKE_MSVC_RUNTIME_LIBRARY}"
  "-DCMAKE_C_FLAGS=${SUPERBUILD_LIGHT_C_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_EXE_LINKER_FLAGS=${SUPERBUILD_EXE_LINKER_FLAGS} ${SUPERBUILD_IPO_OPTS}"
  "-DCMAKE_STATIC_LINKER_FLAGS=${SUPERBUILD_STATIC_LINKER_FLAGS}"
  ${GENERATOR_ARGS}
)
# Copy documentaton from BUILDROOT to PREFIX
ExternalProject_Add_Step(sqlean post_install
  COMMENT "Installing Sqlean documentation into ${ONELUAPRO_PREFIX}"
  DEPENDEES install
  # copy docs
  COMMAND ${CMAKE_COMMAND} -E make_directory
  ${ONELUAPRO_PREFIX}/share/doc
  COMMAND ${CMAKE_COMMAND} -E copy_directory
  ${ONELUAPRO_BUILDROOT}/share/doc/sqlean
  ${ONELUAPRO_PREFIX}/share/doc/sqlean
)
# Package registration
olp_package(sqlean VERSION ${SQLEAN_VER}
  KIND DEPENDENCY LICENSE MIT
  CATEGORY "Database Interfaces"
  URL https://github.com/OneLuaPro/sqlean
  DESCRIPTION "Large set of SQLite extensions")
# licenses/sqlean.txt: notices of third-party code that are only in the
# headers of the source files. Compare them after an update of sqlean.
olp_license_files(sqlean
  LICENSE
  src/regexp/pcre2/LICENSE
  "${CMAKE_CURRENT_SOURCE_DIR}/packages/licenses/SQLite.txt"
  "${CMAKE_CURRENT_SOURCE_DIR}/packages/licenses/sqlean.txt"
  "${CMAKE_CURRENT_SOURCE_DIR}/packages/licenses/xxHash.txt")
olp_doc(sqlean PATH sqlean/sqlean.html
  LABEL "SQLite Database Interface Extras")
