cmake_minimum_required(VERSION 3.23)
project(linenumbers C)

include(../../cmake/axon.cmake)

axon_add_plugin(linenumbers plugin.c format.c)
