cmake_minimum_required(VERSION 3.23)
project(insert C)

include(../../cmake/axon.cmake)

axon_add_plugin(insert plugin.c)
