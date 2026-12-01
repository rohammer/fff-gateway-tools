#!/usr/bin/perl -w

use strict;
use IO::Socket::UNIX qw( SOCK_STREAM );
use JSON::XS;
use Data::Dumper;
$Data::Dumper::Indent = 1;
$Data::Dumper::Terse  = 1;

$ARGV[0] or die("Usage: status.pl <socket> [ips|keys|json]\n");

my $socket = IO::Socket::UNIX->new(
   Type => SOCK_STREAM,
   Peer => $ARGV[0],
)
   or die("Can't connect to server: $!\n");

local $/;
my $json_array = eval { decode_json(<$socket>) };
die "Invalid fastd status response: $@\n" if $@;
close $socket or die "Can't close socket: $!\n";

die "Invalid fastd status response\n"
   unless ref($json_array) eq 'HASH'
       && ref($json_array->{peers}) eq 'HASH';

if (defined $ARGV[1]) {
    if ($ARGV[1] eq 'ips') {
        foreach my $fastdkey (sort keys %{ $json_array->{peers} }) {
            my $peer = $json_array->{peers}->{$fastdkey};
            print $peer->{address}, "\n" if ref($peer) eq 'HASH'
                && defined $peer->{address};
        }
    } elsif ($ARGV[1] eq 'keys') {
        foreach my $fastdkey (sort keys %{ $json_array->{peers} }) {
            print $fastdkey, "\n";
        }
    } elsif ($ARGV[1] eq 'json') {
        print Dumper($json_array);
    } else {
        die "Usage: status.pl <socket> [ips|keys|json]\n";
    }
} else {
    my $i = 1;
    foreach my $fastdkey (sort keys %{ $json_array->{peers} }) {
        my $peer = $json_array->{peers}->{$fastdkey};
        next unless ref($peer) eq 'HASH';

        print "peer $i\n";
        print "address:  ", ($peer->{address} // 'unknown'), "\n";
        print "fastdkey: $fastdkey\n";

        my $mac;
        my $mac_addresses = $peer->{connection}->{mac_addresses}
            if ref($peer->{connection}) eq 'HASH';
        $mac = $mac_addresses->[0]
            if ref($mac_addresses) eq 'ARRAY' && @$mac_addresses;
        print "mac:      ", ($mac // 'unknown'), "\n";
        $i++;
    }
}
