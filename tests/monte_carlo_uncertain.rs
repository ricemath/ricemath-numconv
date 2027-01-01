//! Monte Carlo checks for measured function uncertainty.

use num_core::measured::Measured;
use ricemath_numconv::{nearest_fraction_error, nearest_fraction_error_u};

struct Generator {
    state: u64,
    spare: Option<f64>,
}

impl Generator {
    fn new(seed: u64) -> Self {
        Self {
            state: seed,
            spare: None,
        }
    }

    fn uniform_open(&mut self) -> f64 {
        self.state = self.state.wrapping_add(0x9E37_79B9_7F4A_7C15);
        let mut value = self.state;
        value = (value ^ (value >> 30)).wrapping_mul(0xBF58_476D_1CE4_E5B9);
        value = (value ^ (value >> 27)).wrapping_mul(0x94D0_49BB_1331_11EB);
        value ^= value >> 31;
        let high = u32::try_from(value >> 32).unwrap_or(0);
        (f64::from(high) + 0.5) / 4_294_967_296.0
    }

    fn normal(&mut self) -> f64 {
        if let Some(spare) = self.spare.take() {
            return spare;
        }
        let radius = (-2.0 * self.uniform_open().ln()).sqrt();
        let angle = core::f64::consts::TAU * self.uniform_open();
        self.spare = Some(radius * angle.sin());
        radius * angle.cos()
    }
}

#[test]
fn fixed_seed_simulations_match_each_measured_fraction_result() {
    let points = [(0.3, 16), (-2.3, 16), (0.52, 10)];
    let mut generator = Generator::new(0x4D43_5F55_4E43_4552);
    let samples = 20_000_u32;

    for (value, denominator) in points {
        let uncertainty = 0.001;
        let measured = Measured::new(value, uncertainty).unwrap();
        let expected = nearest_fraction_error_u(measured, denominator).unwrap();
        assert!(expected.warning.is_none());

        let mut mean = 0.0;
        let mut sum_squared_deviations = 0.0;
        for index in 1..=samples {
            let input = value + uncertainty * generator.normal();
            let output = nearest_fraction_error(input, denominator).unwrap();
            let count = f64::from(index);
            let delta = output - mean;
            mean += delta / count;
            sum_squared_deviations += delta * (output - mean);
        }
        let sample_std_dev = (sum_squared_deviations / f64::from(samples - 1)).sqrt();
        assert!(
            (sample_std_dev - expected.std_dev).abs() <= expected.std_dev * 0.05,
            "x={value}, denominator={denominator}: simulated std_dev={sample_std_dev}, reported std_dev={}",
            expected.std_dev
        );
        assert!(
            (mean - expected.value).abs() <= expected.std_dev * 0.05,
            "x={value}, denominator={denominator}: simulated mean={mean}, reported value={}",
            expected.value
        );
    }
}
