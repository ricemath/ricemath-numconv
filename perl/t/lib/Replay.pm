package Replay;

use strict;
use warnings;

use Carp qw(croak);
use Exporter 'import';
use Math::BigInt            ();
use Math::RiceMath::Numconv ();

our @EXPORT_OK = qw(read_results table run_line bits_f64 bits_f32 split_i128 join_i128);

# Fixture function name => public sub, argument kinds, result kind.
# Argument kinds: t text, i128, u128, u16, u32.
my %TABLE = (
    roman                  => [ 'write_roman',            [qw(u16)],      'text' ],
    cardinal               => [ 'write_cardinal',         [qw(i128)],     'text' ],
    ordinal                => [ 'write_ordinal',          [qw(u128)],     'text' ],
    ordinal_number         => [ 'write_ordinal_number',   [qw(u128)],     'text' ],
    balanced_ternary       => [ 'write_balanced_ternary', [qw(i128)],     'text' ],
    radix                  => [ 'write_radix',            [qw(i128 u32)], 'text' ],
    negative_radix         => [ 'write_negative_radix',   [qw(i128 u32)], 'text' ],
    parse_roman            => [ 'parse_roman',            [qw(t)],        'u16' ],
    parse_cardinal         => [ 'parse_cardinal',         [qw(t)],        'i128' ],
    parse_radix            => [ 'parse_radix',            [qw(t u32)],    'i128' ],
    parse_negative_radix   => [ 'parse_negative_radix',   [qw(t u32)],    'i128' ],
    parse_balanced_ternary => [ 'parse_balanced_ternary', [qw(t)],        'i128' ],
);

sub table { return \%TABLE; }

sub bits_f64 { my ($x) = @_; return sprintf '%016x', unpack 'Q<', pack 'd<', $x; }
sub bits_f32 { my ($x) = @_; return sprintf '%08x',  unpack 'L<', pack 'f<', $x; }

# Splits a decimal i128 into the record of the C header.
sub split_i128 {
    my ($dec) = @_;
    my $n     = Math::BigInt->new($dec);
    my $p64   = Math::BigInt->new(2)->bpow(64);
    my $p128  = Math::BigInt->new(2)->bpow(128);
    $n->badd($p128) if $n->is_neg;
    my $low  = $n->copy->bmod($p64);
    my $high = $n->copy->brsft(64);
    $high->bsub($p64) if $high >= $p64 / 2;
    return { high => $high->bstr + 0, low => $low->bstr };
}

sub join_i128 {
    my ($rec) = @_;
    my $n = Math::BigInt->new( $rec->{high} )->blsft(64)->badd( Math::BigInt->new( $rec->{low} ) );
    return $n->bstr;
}

sub _hex_text { my ($s) = @_; return 't' . unpack 'H*', $s; }

sub _decode_arg {
    my ( $kind, $field ) = @_;
    if ( $kind eq 't' ) {
        my ($hex) = $field =~ m{\At([0-9a-f]*)\z}xms;
        croak "bad text $field" if !defined $hex;
        return pack 'H*', $hex;
    }
    my ($dec) = $field =~ m{\Ai(-?\d+)\z}xms;
    croak "bad integer $field" if !defined $dec;
    return split_i128($dec)    if $kind eq 'i128' || $kind eq 'u128';
    return $dec + 0;
}

# Reads the results file. Returns ( [R lines as array refs], END count or undef ).
sub read_results {
    my ($path) = @_;
    open my $fh, '<', $path or croak "$path: $!";
    my @lines = <$fh>;
    close $fh or croak "$path: $!";
    my ( @rows, $end );
    for my $line (@lines) {
        chomp $line;
        next if $line eq q{};
        my ($count) = $line =~ m{\AEND\s+(\d+)\z}xms;
        if ( defined $count ) { $end = $count; next; }
        my @f = split /\t/xms, $line, -1;
        croak "bad line: $line" if @f != 8 || $f[0] ne 'R';
        push @rows, \@f;
    }
    return ( \@rows, $end );
}

# Runs one R line; returns ( status, results, detail ) in the file's form.
sub run_line {
    my ($row) = @_;
    my ( undef, undef, undef, $name, $args ) = @{$row};
    my ($function) = split /:/xms, $name;
    my $entry      = $TABLE{$function} or croak "no table entry for $function";
    my ( $sub, $kinds, $result ) = @{$entry};
    my @fields = split /,/xms, $args;
    my @arg    = map { _decode_arg( $kinds->[$_], $fields[$_] ) } 0 .. $#{$kinds};
    my $code   = Math::RiceMath::Numconv->can($sub) or croak "no sub $sub";
    my $value  = eval { $code->(@arg) };

    if ( my $err = $@ ) {
        croak "$err" if !ref $err || !$err->can('status');
        my $field = $err->field;
        return ( $err->status, q{-}, length $field ? $field : q{-} );
    }
    return ( 0, _hex_text($value),       q{-} ) if $result eq 'text';
    return ( 0, 'i' . $value,            q{-} ) if $result eq 'u16';
    return ( 0, 'i' . join_i128($value), q{-} );
}

1;

__END__

=head1 NAME

Replay - helpers of the fixture replay test 10-replay.t

=head1 DESCRIPTION

Reads the results file of the Rust core, maps each function name to the
public sub of Math::RiceMath::Numconv, and gives status, result and detail
field in the form of the file.

=cut
