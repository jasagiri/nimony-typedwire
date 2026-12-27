# Also observed: the same change with do instead of Module::Refresh.
use strict;
use warnings;
use File::Copy qw(copy);

sub put {
    my ($version) = @_;
    copy("$version/Shop.pm", "Shop.pm") or die "copy: $!";
    do "./Shop.pm" or die $@ || $!;
}

put("v1");
my $state = { count => 0, stop => 0 };
my $kept = \&Shop::step;
my $compiled = sub { Shop::step($_[0]) };
die "v1 does not answer old\n" unless $compiled->($state) eq "old";
put("v2");
my $direct = $compiled->($state);
die "the new code did not arrive: $direct\n" unless $direct eq "new";
my $reference = $kept->($state);

put("v1");
my ($round, @seen) = (0);
Shop->can("loop")->($state, \@seen, sub {
    put("v2") if ++$round == 1;
    $state->{stop} = 1 if $round > 20;
});
my %after = map { $_ => 1 } @seen;
print "also\twith do: a call compiled before answered $direct, a kept reference $reference, ",
    "the running loop [", join(",", sort keys %after), "]\n";
