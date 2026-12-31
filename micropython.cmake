# tsmux CMake glue (see micropython.mk).
# --- which tsmux this firmware was built from ---------------------------
# Computed at build time from this repo's own git, never stored; "unknown" when
# there is no git (a tarball). Read on a target as <module>.__revision__.
execute_process(
    COMMAND git -C ${CMAKE_CURRENT_LIST_DIR} describe --always --dirty --abbrev=7
    OUTPUT_VARIABLE TSMUX_REVISION
    OUTPUT_STRIP_TRAILING_WHITESPACE
    ERROR_QUIET)
if(NOT TSMUX_REVISION)
    set(TSMUX_REVISION "unknown")
endif()

# The _api headers come from the natmod kit. Set MODULE_API_DIR to its
# natmod/include folder if the kit is not checked out beside this module.
if(MODULE_API_DIR)
    set(TSMUX_API_DIR "${MODULE_API_DIR}")
elseif(DEFINED ENV{MODULE_API_DIR})
    set(TSMUX_API_DIR "$ENV{MODULE_API_DIR}")
else()
    foreach(_kit micropython-natmod .micropython-natmod)
        set(TSMUX_API_DIR "${CMAKE_CURRENT_LIST_DIR}/../${_kit}/natmod/include")
        if(EXISTS "${TSMUX_API_DIR}/module_api.h")
            break()
        endif()
        unset(TSMUX_API_DIR)
    endforeach()
    if(NOT TSMUX_API_DIR)
        message(FATAL_ERROR
            "tsmux: set MODULE_API_DIR to the kit's natmod/include or clone the kit beside tsmux.\n"
            "  git clone https://github.com/PyDevices/micropython-natmod\n"
            "Check out NATMOD_KIT_REF from natmod/Makefile.")
    endif()
endif()

add_library(usermod_tsmux INTERFACE)
target_compile_definitions(usermod_tsmux INTERFACE TSMUX_REVISION=\"${TSMUX_REVISION}\")
target_sources(usermod_tsmux INTERFACE
    ${CMAKE_CURRENT_LIST_DIR}/src/mod_tsmux.c
    ${CMAKE_CURRENT_LIST_DIR}/src/tsmux_core.c
)
target_include_directories(usermod_tsmux INTERFACE
    ${TSMUX_API_DIR}
    ${CMAKE_CURRENT_LIST_DIR}/src
)
target_link_libraries(usermod INTERFACE usermod_tsmux)
