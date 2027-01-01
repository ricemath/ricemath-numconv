# Numbers with an uncertainty

Start with the plain call. It gives the difference between a value and its rounded fraction.

```rust
use ricemath_numconv::nearest_fraction_error;
fn main() -> Result<(), ricemath_numconv::Error> {
    let residual = nearest_fraction_error(0.125, 16)?;
    assert_eq!(format!("{residual:.4}"), "0.0000");
    println!("{residual:.4}");
    Ok(())
}
```

Output: `0.0000`.

## Without uncertainty nothing changes

The plain call above keeps its inputs, result, and errors.
Use it when you need only the rounding residual.

`std_dev` means one standard deviation: the size of the spread assigned to a measurement.
It has the same unit as the measured value. It is not a guaranteed error bound.
`std_dev = 0` means an exact number in this calculation.
It adds no measurement uncertainty. It does not remove floating-point rounding.

## A measured value beside the plain value

Use `nearest_fraction_error_u` when the residual must carry the input measurement uncertainty.
This library uses a value with one standard deviation for each measured input.
It does not take an array of standard deviations beside a data array.
The measured call is available in Rust.

For daily work, compare a measured part length with a grid of sixteenths.
First divide the length and its standard deviation by one chosen length unit.
The resulting inputs and outputs are dimensionless ratios.
Here the length ratio is `0.125`, with standard deviation `0.001`.
The denominator `16` is an exact grid setting. Only `x` is measured.

```rust
use num_core::measured::Measured;
use ricemath_numconv::{nearest_fraction_error, nearest_fraction_error_u};
fn main() -> Result<(), Box<dyn core::error::Error>> {
    let plain = nearest_fraction_error(0.125, 16)?;
    let measured = nearest_fraction_error_u(Measured::new(0.125, 0.001)?, 16)?;
    assert_eq!(measured.value.to_bits(), plain.to_bits());
    assert_eq!(measured.warning, None);
    let output = format!(
        "plain: {plain:.4}; measured: {:.4} +/- {:.4}",
        measured.value, measured.std_dev,
    );
    assert_eq!(output, "plain: 0.0000; measured: 0.0000 +/- 0.0010");
    println!("{output}");
    Ok(())
}
```

Output: `plain: 0.0000; measured: 0.0000 +/- 0.0010`.
Use the checked shared number crate through the `num_core` dependency alias, as this crate does.
`Measured::new` rejects a negative, infinite, or NaN standard deviation.
It leaves the value range check to the called function.
`Measured::exact(value)` is the form with zero standard deviation.

## Warnings and unavailable results

A successful result has `value`, `std_dev`, and `warning` fields.
`warning` is `None` in the example above.
The slope code can return `Some(Warning { kind: WarningKind::NearLimit, input: "x" })`.
It does this if a trial at `x - 2 * std_dev` or `x + 2 * std_dev` fails the plain call.
A warning keeps the result available; inspect it before you use that result.
This is a domain check, not a check that uncertainty stays within one rounding cell.

An unavailable slope gives `Err(Error::InvalidInput { name: "x", reason: "no single finite slope at this input" })`.
This function uses the library error, rather than a separate unavailable result field.
A rounding tie has no single slope for a measured input.
An exact input needs no slope, even at a tie.

```rust
use num_core::measured::Measured;
use ricemath_numconv::{nearest_fraction_error, nearest_fraction_error_u, Error};
fn main() -> Result<(), Box<dyn core::error::Error>> {
    // Halfway between zero and 1/16.
    let result = nearest_fraction_error_u(Measured::new(0.03125, 0.001)?, 16);
    assert_eq!(result, Err(Error::InvalidInput {
        name: "x", reason: "no single finite slope at this input",
    }));
    let exact = nearest_fraction_error_u(Measured::exact(0.03125), 16)?;
    assert_eq!(exact.value.to_bits(), nearest_fraction_error(0.03125, 16)?.to_bits());
    assert_eq!(exact.std_dev.to_bits(), 0.0_f64.to_bits());
    assert_eq!(format!("exact: {:.5} +/- {:.5}", exact.value, exact.std_dev),
        "exact: 0.03125 +/- 0.00000");
    println!("exact: {:.5} +/- {:.5}", exact.value, exact.std_dev);
    assert!(Measured::new(0.125, -0.001).is_err());
    assert!(nearest_fraction_error_u(Measured::exact(0.125), 0).is_err());
    assert!(nearest_fraction_error_u(Measured::exact(f64::NAN), 16).is_err());
    Ok(())
}
```

Output for the exact input: `exact: 0.03125 +/- 0.00000`.
The measured input returns the error shown in the assertion.
The plain call's invalid input and overflow errors also apply to the measured call.

## First-order method and dependent inputs

The method is first order. It multiplies the local slope by the input standard deviation.
It compares slopes from both sides and at two step widths.
Between rounding ties the residual is the input minus a constant, so its slope is one.
The method rejects slopes that cannot resolve the rounding grid.
It does not model a distribution that crosses a rounding jump.
Keep the measurement spread small enough that a local slope is useful.

The current public call has one measured input and one exact setting.
It has no covariance input for measurements that depend on each other.
If you compute `x` from dependent measurements, account for their dependence when you obtain its standard deviation.
Do not treat dependent inputs as independent measurements.

## Related

See the [function reference](../pages/functions.md#nearest_fraction_error),
the [method](../methods/exact.md#nearest_fraction_error_u),
and the [guide index](index.md).
