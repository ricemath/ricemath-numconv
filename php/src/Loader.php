<?php

declare(strict_types=1);

namespace RiceMath\Numconv;

/** Find and open the C library. The order is the variable, php/lib/, then the system search. */
final class Loader
{
    public const ENVIRONMENT = 'RICEMATH_NUMCONV_LIB';

    private static ?\FFI $ffi = null;

    public static function fileName(): string
    {
        return match (PHP_OS_FAMILY) {
            'Windows' => 'ricemath_numconv_capi.dll',
            'Darwin' => 'libricemath_numconv_capi.dylib',
            default => 'libricemath_numconv_capi.so',
        };
    }

    /** Return the FFI object. The first call opens the library. */
    public static function ffi(): \FFI
    {
        return self::$ffi ??= self::open();
    }

    /** Open the library with the given candidates (for tests). A null entry is the system search. */
    public static function openFrom(array $candidates): \FFI
    {
        $declarations = file_get_contents(__DIR__ . '/declarations.h');
        if ($declarations === false) {
            throw new \RuntimeException('numconv: cannot read ' . __DIR__ . '/declarations.h');
        }
        $tried = [];
        foreach ($candidates as $candidate) {
            $label = $candidate ?? ('system search for ' . self::fileName());
            try {
                if ($candidate !== null && !is_file($candidate)) {
                    throw new \FFI\Exception('no such file');
                }
                return \FFI::cdef($declarations, $candidate ?? self::fileName());
            } catch (\FFI\Exception $error) {
                $tried[] = $label . ' (' . $error->getMessage() . ')';
            }
        }
        throw new \RuntimeException(
            'numconv: cannot load the C library ' . self::fileName() . '. Tried: ' . implode('; ', $tried)
            . '. Set ' . self::ENVIRONMENT . ' to the file.'
        );
    }

    private static function open(): \FFI
    {
        $candidates = [];
        $variable = getenv(self::ENVIRONMENT);
        if (is_string($variable) && $variable !== '') {
            $candidates[] = $variable;
        } else {
            $candidates[] = dirname(__DIR__) . '/lib/' . self::fileName();
            $candidates[] = null;
        }
        return self::openFrom($candidates);
    }
}
