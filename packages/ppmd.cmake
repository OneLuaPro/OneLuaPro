# ------------------------------------------------------------------------------
# ppmd - PPMd compression out of the source code of 7-Zip, unaltered, original.
# Only the source code: 7-Zip has no build for this part alone, the files
# C/Ppmd8*.c are compiled by minizip-ng (see there), the only package that needs
# them. A new version of 7-Zip only matters if these files have changed
set(PPMD_VER "26.07")
ExternalProject_Add(ppmd
  PREFIX ${PROJECT_NAME}/ppmd
  GIT_REPOSITORY https://github.com/ip7z/7zip.git
  GIT_TAG ${PPMD_VER}
  GIT_SHALLOW TRUE
  GIT_PROGRESS FALSE
  CONFIGURE_COMMAND ""
  BUILD_COMMAND ""
  INSTALL_COMMAND ""
)
# Package registration
olp_package(ppmd VERSION ${PPMD_VER}
  KIND DEPENDENCY LICENSE LicenseRef-Public-Domain
  TITLE "PPMd"
  URL https://github.com/ip7z/7zip
  DESCRIPTION "PPMd compression, from 7-Zip")
# DOC/License.txt is for the other parts of 7-Zip
olp_license_files(ppmd "${CMAKE_CURRENT_SOURCE_DIR}/packages/licenses/PPMd.txt")
