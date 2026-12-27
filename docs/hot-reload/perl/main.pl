# One process for all questions. Module::Refresh loads Shop.pm again when the file has changed.
use strict;
use warnings;
use File::Copy qw(copy);
use lib "$ENV{PREFIX}/perl/lib", ".";
use Module::Refresh;

$| = 1;
my $stamp = time;

sub say_answer { print join("\t", @_), "\n" }

# Saves another version over Shop.pm, lets Module::Refresh look and checks that a call runs it.
sub save {
    my ($version, $state) = @_;
    copy("$version/Shop.pm", "Shop.pm") or die "copy: $!";
    $stamp += 10;
    utime $stamp, $stamp, "Shop.pm" or die "utime: $!";
    Module::Refresh->refresh;
    my $word = { v1 => "old", v2 => "new" }->{$version} // $version;
    my $got = Shop->can("step")->($state);
    die "the new code did not arrive: $version answers $got\n" unless $got eq $word;
}

copy("v1/Shop.pm", "Shop.pm") or die "copy: $!";
require Shop;
Module::Refresh->new;
printf "perl: %vd\n", $^V;
print "Module::Refresh: $Module::Refresh::VERSION\n";

my $state = { count => 0, stop => 0 };
my $cart = Cart->new;
die "v1 does not answer old\n" unless Shop->can("step")->($state) eq "old";

# The loop runs here. The new version is saved from inside it, so the loop is running
# when its own sub is replaced; twenty rounds later it is told to stop.
my $direct = sub { Shop::step($_[0]) };    # a call compiled before the change
my ($compiled, $reference, $held) = ("", "", \&Shop::step);
my (@seen, $round, $before, $made, $made_after, $calls, $own, $kept, $from_new, @warned);
local $SIG{__WARN__} = sub { push @warned, $_[0]; print STDERR @_ };
Shop->can("loop")->($state, \@seen, sub {
    $round++;
    if ($round == 1) {
        $before = $state->{count};
        $calls = Shop->can("calls")->();
        $made = Shop->can("made_count")->();
        save("v2", $state);
        my $now = Shop->can("calls")->();
        $made_after = Shop->can("made_count")->();
        $own = $now > $calls ? "went on" : "started again ($calls before, $now after)";
        $from_new = @seen;
        $reference = eval { $held->($state) } // "died";
        $compiled = eval { $direct->($state) } // do { (my $e = $@) =~ s/ at \S+ line \d+\.?\s*//; "died: $e" };
    }
    $state->{stop} = 1 if $round > 20;
});
die "the loop did not run\n" unless @seen > 20;

$kept = $state->{count} > $before && $cart->price == 5;
say_answer("keeps-state", !$kept ? "no" : $compiled eq "new" && $made_after > $made ? "yes" : "partly",
    "only a call by name reaches the new sub, a call Shop::step compiled before $compiled, a reference kept from before " . ($reference eq "new" ? "answered new" : $reference) . "; " .
    "the counter went on from $before to $state->{count}, price " . $cart->price . "; the counter of the file, declared with our and //=, went from $made to $made_after; a my variable set with = $own");

die "a new object has no discount\n" unless exists Cart->new->{discount};
say_answer("new-fields", exists $cart->{discount} ? "yes" : "no",
    exists $cart->{discount} ? "the old object has the field" : "a new object has the field, the old one does not");

my %after = map { $_ => 1 } @seen[$from_new .. $#seen];
my ($undef) = grep { /active subroutine/ } @warned;
chomp(my $why = $undef // "");
$why =~ s/ at \S+ line \d+\.?//;
# The same change under a loop that goes to its own name with goto in each round.
save("v1", $state);
my (@again, $from);
$round = 0;
$state->{stop} = 0;
Shop->can("loop_again")->($state, \@again, sub {
    if (++$round == 1) {
        save("v2", $state);
        $from = @again;
    }
    $state->{stop} = 1 if $round > 10000;
});
die "the loop with goto did not run\n" unless @again > 10000;
my %moved = map { $_ => 1 } @again[$from .. $#again];
say_answer("loop-moves-on", $after{new} ? "yes" : $moved{new} ? "partly" : "no",
    "the loop goes on with [" . join(",", sort keys %after) . "]; one written with goto &{Shop->can(...)} goes on with [" .
    join(",", sort keys %moved) . "]" . ($why ? "; Perl warned: $why" : ""));
save("v2", $state);

save("misfit", $state);
my @kinds = map { ref($_->price) || "number" } $cart, Cart->new;
say_answer("refuses-misfit", $kinds[0] eq $kinds[1] ? "yes" : "no",
    "accepted: price is a $kinds[0] in the old object and $kinds[1] in a new one");

save("v2", $state);
$before = $state->{count};
save("v1", $state);
my $back = $state->{count} > $before;
say_answer("way-back", $back ? "partly" : "no",
    "loading the old file again runs the old code with the count of now ($state->{count}); there is no command for it");
