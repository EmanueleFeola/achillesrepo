//*****************************************************************
// Copyright © 2010 Moog-FCS B.V.
//*****************************************************************
//
// file    : HapticAPI.h
// purpose : See *.cpp file ( HapticAPI C interface )
// history : See *.cpp file
// ----------------------------------------------------------------

#ifndef HAPTICAPI_H_
#define HAPTICAPI_H_

#include <stdint.h>

#if defined (_WIN32) || defined (_WIN64)
#define HAPTICAPI_WINDOWS 1
#endif

#ifdef HAPTICAPI_WINDOWS
#ifdef HAPTICAPI_EXPORTS
#define HAPTIC_API __declspec(dllexport) 
#else
#define HAPTIC_API __declspec(dllimport)
#endif
#else
#define HAPTIC_API
#endif

#ifndef HAPTICAPI_WINDOWS
#include <stdbool.h>
#endif

typedef struct {
   char address [32];
   char device  [32];
   char name    [32];
   char version [32];
   char date    [32];
   char os      [32];
} deviceInfo_t;

#ifdef __cplusplus
	extern "C" { 
#endif

// HapticAPI
HAPTIC_API int  haDevicesGetList           ( deviceInfo_t inDeviceInfo[], int inSize );

#define HARET_SUCCESS 0
#define HARET_ERROR -1

// Haptic Device
HAPTIC_API void* haDeviceOpen              ( const char* inAddress );
HAPTIC_API int  haDeviceClose              ( const void* inDev );
HAPTIC_API int  haDeviceSendString         ( const void* inDev, const char* inCommand, char* outCommand );
HAPTIC_API int  haGetAPIDllVersion         ( char* outVersion );

// Realtime DataLogger
//typedef float** matrix;
#define DEF_FLUSHSIZE_MAX     2048
#define DEF_SUBSAMPLE_RATIO   1

HAPTIC_API void* haDataLoggerOpen          ( const char* inAddress );
HAPTIC_API int  haDataLoggerClose          ( void* inDataLogger );


HAPTIC_API int  haDataLoggerConfigure      ( void* inDataLogger, const int inFlushSizeMax, const int inSubSampleRatio, const bool inStopOnOverflow);
//HAPTIC_API void haDataLoggerAllocMatrix    ( const int inFlushSizeMax, const int inColumnCount, matrix& ioMatrix );
//HAPTIC_API void haDataLoggerFreeMatrix     ( const int inFlushSizeMax, const int inColumnCount, matrix& ioMatrix );

HAPTIC_API int  haDataLoggerAddParameter   ( void* inDataLogger, const char* inParameter, int* outColumnCount );
HAPTIC_API int  haDataLoggerRemoveParameter( void* inDataLogger, const char* inParameter, int* outColumnCount );
HAPTIC_API int  haDataLoggerRemoveAllParameters ( void* inDataLogger );

HAPTIC_API int  haDataLoggerStart          ( void* inDataLogger );
HAPTIC_API int  haDataLoggerStop           ( void* inDataLogger );
HAPTIC_API int  haDataLoggerGetStatus      ( void* inDataLogger, bool* outLogging, int* outBufferSize, int* outFlushSizeMax, int* outColumnCount );

//HAPTIC_API int  haDataLoggerFlushMatrix    ( void* inDataLogger, matrix& outMatrix );
HAPTIC_API int  haDataLoggerFlushVector    ( void* inDataLogger, float* outData );

#ifdef HAPTICAPI_WINDOWS
HAPTIC_API int  haDataLoggerStartThread    ( void* inDataLogger, const char* inFileName, uintptr_t* outProcessHandle );
HAPTIC_API int  haDataLoggerStopThread     ( void* inDataLogger, uintptr_t inProcessHandle );
#endif

#ifdef __cplusplus
}
#endif

#endif

