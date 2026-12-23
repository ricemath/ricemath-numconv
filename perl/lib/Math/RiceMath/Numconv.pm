package Math::RiceMath::Numconv;

use strict;
use warnings;

use Exporter 'import';

our $VERSION   = '0.0.0';
our @EXPORT_OK = ();

1;

__END__

=head1 NAME

Math::RiceMath::Numconv - number conversion through the ricemath-numconv C library

=head1 SYNOPSIS

    use Math::RiceMath::Numconv ();
    print "$Math::RiceMath::Numconv::VERSION\n";

=head1 DESCRIPTION

This module binds the C library of ricemath-numconv with L<FFI::Platypus>.
It has no XS code. This first part only makes the dist. Later parts add the functions.

=head1 LICENSE

MIT OR Apache-2.0

=cut
