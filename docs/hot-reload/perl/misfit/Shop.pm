package Cart;
sub new {
    my ($class) = @_;
    return bless { price => ["5", "EUR"] }, $class;
}
sub price { $_[0]{price} }

package Shop;
my $calls = 0;    # set at the top level of the reloaded file
sub calls { $calls }
our $made //= 0;    # the same, but kept when the file is run again
sub made_count { $made }

sub step {
    my ($state) = @_;
    $calls++;
    $made++;
    $state->{count}++;
    return "misfit";
}

# Never returns until told to; calls $wait each round so the program can look on.
sub loop {
    my ($state, $seen, $wait) = @_;
    until ($state->{stop}) {
        push @$seen, "misfit";
        $wait->();
    }
}
# A loop written for a change: each round goes to the sub of that name anew, in the same stack frame.
sub loop_again {
    my ($state, $seen, $wait) = @_;
    return if $state->{stop};
    push @$seen, "misfit";
    $wait->();
    goto &{ Shop->can("loop_again") };
}
1;
