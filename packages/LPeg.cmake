# ------------------------------------------------------------------------------
# LPeg
#set(LPEG_VER "origin/master")
set(LPEG_VER "v1.1.0-6-g645d404")
ExternalProject_Add(LPeg
  PREFIX ${PROJECT_NAME}/LPeg
  GIT_REPOSITORY https://github.com/OneLuaPro/LPeg.git
  GIT_TAG ${LPEG_VER}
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
add_dependencies(LPeg lua)
# Package registration
olp_package(LPeg VERSION ${LPEG_VER}
  KIND COMPONENT LICENSE MIT
  CATEGORY "Data Processing & Formats"
  URL https://github.com/OneLuaPro/LPeg
  REQUIRE lpeg re
  DESCRIPTION "Parsing Expression Grammars")
olp_doc(LPeg PATH lpeg/index.html
  LABEL "Parsing Expression Grammars")
olp_doc(LPeg PATH lpeg/re.html
  LABEL "Regex Syntax for LPeg" NAME re)
