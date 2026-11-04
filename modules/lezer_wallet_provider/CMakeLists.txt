cmake_minimum_required(VERSION 3.14)
project(LezerWalletProviderPlugin LANGUAGES CXX)

if(DEFINED ENV{LOGOS_MODULE_BUILDER_ROOT})
    include($ENV{LOGOS_MODULE_BUILDER_ROOT}/cmake/LogosModule.cmake)
else()
    message(FATAL_ERROR "LOGOS_MODULE_BUILDER_ROOT is not set.")
endif()

configure_file(${CMAKE_CURRENT_SOURCE_DIR}/metadata.json
               ${CMAKE_CURRENT_BINARY_DIR}/metadata.json COPYONLY)

logos_module(NAME lezer_wallet_provider)

# The Rust staticlib references PC/SC symbols, but Cargo's native link flags
# do not reach the module-builder's C++ plugin link. Resolve them in the
# plugin itself instead of relying on the host to preload PCSC.
if(APPLE)
    target_link_options(lezer_wallet_provider_module_plugin PRIVATE "SHELL:-framework PCSC")
endif()
