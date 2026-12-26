use strict;
use warnings;
use Test::More;
use lib '.';
{
    package LocalPrefs;
    sub new { bless {values => {}}, shift }
    sub init { }
    sub get { $_[0]{values}{$_[1]} }
    sub set { $_[0]{values}{$_[1]} = $_[2] }
    package Slim::Utils::Prefs;
    our $PREFS = LocalPrefs->new;
    sub preferences { $PREFS }
    $INC{'Slim/Utils/Prefs.pm'} = __FILE__;
}
require 'ListenBrainzGuidance/Provider.pm';
my $descriptor = Plugins::ListenBrainzGuidance::Provider::guidance_provider_descriptor_v1();
is($descriptor->{protocol_version}, 1, 'descriptor protocol version');
is($descriptor->{native_spi}{spi_version}, 3, 'native descriptor requires v3');
is($descriptor->{native_spi}{protocol}, 'bliss-guidance-jsonl-v3', 'native protocol is v3');
is($descriptor->{native_spi}{host_budget_ms}, 12000, 'host budget covers the native acquisition deadline');
is($descriptor->{provider_id}, 'listenbrainz', 'unique Lyrion provider id');
is($descriptor->{native_spi}{provider_id}, 'listenbrainz-guidance', 'unique native provider id');
is_deeply($descriptor->{presentation}{similarity_logging}, {
    source_label=>'ListenBrainz', compact_label=>'listenbrainz',
    channel_roles=>{listenbrainz_artist=>'artist', listenbrainz_track=>'track'},
}, 'provider declares generic similarity reporting roles and labels');
is($descriptor->{presentation}{channel_labels}{listenbrainz_artist}, 'GUIDANCE_LISTENBRAINZ_CHANNEL_ARTIST',
    'artist channel has a provider-owned translation token');
is($descriptor->{presentation}{explanations}{'listenbrainz.similar_track'}, 'GUIDANCE_LISTENBRAINZ_EXPLANATION_TRACK',
    'track explanation has a provider-owned translation token');
is_deeply($descriptor->{native_spi}{channels}, {
    similar_artist => 'listenbrainz_artist', similar_track => 'listenbrainz_track',
}, 'native channels retain source identity');
my %controls = map { $_->{key} => $_ } @{$descriptor->{controls}};
is($controls{listenbrainz_track_influence}{factory_default}, 25, 'default recording influence');
is($controls{listenbrainz_artist_level}{factory_default}, 75, 'default artist level');
is($controls{listenbrainz_artist_level}{guidance_policy}, 'target_share_or_bounded', 'artist policy is declared');
is_deeply([@{$controls{listenbrainz_artist_level}}{qw(guidance_signal_interpretation guidance_confidence_handling guidance_combination)}],
    [qw(positive_presence ignore independent)], 'artist control declares its established presence-based scoring semantics');
is_deeply([@{$controls{listenbrainz_track_influence}}{qw(guidance_signal_interpretation guidance_confidence_handling guidance_combination)}],
    [qw(positive_score ignore independent)], 'track control declares its established independently combined score semantics');
ok(!exists $controls{source}, 'LastMix is not exposed as a backend');
is_deeply(Plugins::ListenBrainzGuidance::Provider::guidance_provider_process_environment_v1({}, {}), {}, 'anonymous acquisition needs no credentials');
my $result;
Plugins::ListenBrainzGuidance::Provider::guidance_provider_acquire_artifacts_v1({}, {}, sub { $result = shift });
ok($result->{available}, 'direct acquisition needs no host artifact');
is_deeply($result->{artifacts}, [], 'no LastMix artifact is supplied');
my $valid = '{"provider_id":"listenbrainz-guidance","spi_version":3,"acquisition_modes":["listenbrainz"],"channel_policies":{"listenbrainz_track":["bounded_influence"],"listenbrainz_artist":["bounded_influence","target_share"]}}';
ok(Plugins::ListenBrainzGuidance::Provider::_binary_metadata_compatible($valid), 'compatible native binary is accepted');
{
    no warnings 'redefine';
    local *Plugins::ListenBrainzGuidance::Provider::_provider_status_for_source = sub { return {available=>1, program=>'/trusted/provider'} };
    my $config = Plugins::ListenBrainzGuidance::Provider::guidance_provider_native_spi_config_v1({}, {});
    is($config->{spi_version}, 3, 'native configuration requests v3');
}
ok(!Plugins::ListenBrainzGuidance::Provider::_binary_metadata_compatible('{}'), 'wrong native identity is rejected');
ok(!Plugins::ListenBrainzGuidance::Provider::_binary_metadata_compatible('not json'), 'malformed metadata is rejected');
done_testing();
