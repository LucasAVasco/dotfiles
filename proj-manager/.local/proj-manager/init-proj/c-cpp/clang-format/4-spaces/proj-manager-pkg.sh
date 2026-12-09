#!/bin/bash
#
# Use 4 spaces as indentation in C/C++ files

source ~/.local/proj-manager/libs/package_fs.sh

package_fs_cp ./.clang-format .
package_fs_append_file ./.editorconfig .editorconfig
