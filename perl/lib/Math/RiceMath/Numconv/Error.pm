package Math::RiceMath::Numconv::Error;

use strict;
use warnings;

use overload
    q{""}    => \&message,
    fallback => 1;

our $VERSION = '0.0.0';

my @KIND_NAMES = qw(ok invalid length overflow null internal);

sub new {
    my ( $class, %arg ) = @_;
    my $self = bless {%arg}, $class;
    return $self;
}

sub throw {
    my ( $class, %arg ) = @_;
    die $class->new(%arg);
}

sub kind_name_of {
    my ( $class, $kind ) = @_;
    return $KIND_NAMES[$kind];
}

sub status    { return $_[0]{status} }
sub kind      { return $_[0]{kind} }
sub field     { return $_[0]{field} }
sub reason    { return $_[0]{reason} }
sub position  { return $_[0]{position} }
sub expected  { return $_[0]{expected} }
sub found     { return $_[0]{found} }
sub kind_name { return $_[0]{kind_name} }

sub message {
    my ($self) = @_;
    return $self->{message} if defined $self->{message};
    my $text = join q{ }, grep { defined } $self->{kind_name}, 'error';
    $text .= " in $self->{field}" if defined $self->{field} && length $self->{field};
    $text .= ": $self->{reason}"  if defined $self->{reason} && length $self->{reason};
    return $text;
}

package Math::RiceMath::Numconv::Error::Invalid;
use parent -norequire, 'Math::RiceMath::Numconv::Error';

package Math::RiceMath::Numconv::Error::Length;
use parent -norequire, 'Math::RiceMath::Numconv::Error';

package Math::RiceMath::Numconv::Error::Overflow;
use parent -norequire, 'Math::RiceMath::Numconv::Error';

package Math::RiceMath::Numconv::Error::Null;
use parent -norequire, 'Math::RiceMath::Numconv::Error';

package Math::RiceMath::Numconv::Error::Internal;
use parent -norequire, 'Math::RiceMath::Numconv::Error';

package Math::RiceMath::Numconv::Error::LibraryNotFound;
use parent -norequire, 'Math::RiceMath::Numconv::Error';

1;

__END__

=head1 NAME

Math::RiceMath::Numconv::Error - error classes of Math::RiceMath::Numconv

=head1 SYNOPSIS

    use Math::RiceMath::Numconv::Error ();
    Math::RiceMath::Numconv::Error::Invalid->throw( status => 1, kind => 1 );

=head1 DESCRIPTION

Each non-zero status of the C library is one subclass:
C<Invalid>, C<Length>, C<Overflow>, C<Null> and C<Internal>.
C<LibraryNotFound> is thrown when the C library file is missing.
An object stringifies to its message.

=head1 METHODS

=head2 throw

Class method. Makes an object from the named fields and dies with it.

=head2 new

Class method. Makes an object from the named fields.

=head2 status

The status code of the C function.

=head2 kind

The kind code of the C detail.

=head2 kind_name

The name of the kind, such as C<invalid>.

=head2 field

The name of the argument that failed.

=head2 reason

The reason text of the C detail.

=head2 position

The position of the error in the input, or undef when the C library gives none.

=head2 expected

The expected size, set for a length error.

=head2 found

The size found, set for a length error.

=head2 message

The text of the object.

=head2 kind_name_of

Class method. Gives the kind name of a kind code.

=head1 LICENSE

MIT OR Apache-2.0

=cut
