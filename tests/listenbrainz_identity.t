use strict;
use warnings;
use Test::More;
use lib '.';
{
    package TestPrefs;
    sub new { bless {}, shift }
    sub init { }
    sub get { return undef }
    package Slim::Utils::Prefs;
    sub import { }
    sub preferences { return TestPrefs->new }
    $INC{'Slim/Utils/Prefs.pm'} = __FILE__;
}
require 'ListenBrainzGuidance/Provider.pm';
my $descriptor = Plugins::ListenBrainzGuidance::Provider::guidance_provider_descriptor_v1();
is($descriptor->{provider_id}, 'listenbrainz', 'provider does not collide with Last.fm');
is($descriptor->{native_spi}{provider_id}, 'listenbrainz-guidance', 'native provider has its own identity');
is_deeply($descriptor->{native_spi}{channels}, { similar_artist => 'listenbrainz_artist', similar_track => 'listenbrainz_track' }, 'declares ListenBrainz guidance channels');
my %controls = map { $_->{key} => $_ } @{$descriptor->{controls}};
ok($controls{listenbrainz_artist_level} && $controls{listenbrainz_track_influence}, 'provides independent ListenBrainz controls');
ok(!$controls{source}, 'does not expose a LastMix or API key source selector');
my $metadata = '{"provider_id":"listenbrainz-guidance","spi_version":2,"acquisition_modes":["listenbrainz"],"channel_policies":{"listenbrainz_track":["bounded_influence"],"listenbrainz_artist":["bounded_influence","target_share"]}}';
ok(Plugins::ListenBrainzGuidance::Provider::_binary_metadata_compatible($metadata), 'accepts the ListenBrainz native executable');
{
    no warnings 'redefine';
    local *Plugins::ListenBrainzGuidance::Provider::_program_path = sub { return $^X };
    local *Plugins::ListenBrainzGuidance::Provider::_binary_version = sub { return $metadata };
    local *Plugins::ListenBrainzGuidance::Provider::_binary_graph_compatible = sub { return 1 };
    local *Plugins::ListenBrainzGuidance::Provider::_lastmix_available = sub { return 0 };
    local *Plugins::ListenBrainzGuidance::Provider::_api_key = sub { return '' };
    my $status = Plugins::ListenBrainzGuidance::Provider::guidance_provider_status_v1();
    ok($status->{available}, 'does not require LastMix or a Last.fm API key');
}
{
    no warnings 'redefine';
    local *Plugins::ListenBrainzGuidance::Provider::_provider_status_for_source = sub { return {available => 1, program => '/trusted/listenbrainz'} };
    local *Plugins::ListenBrainzGuidance::Provider::_graph_store_path = sub { return '/trusted/listenbrainz.sqlite' };
    local *Plugins::ListenBrainzGuidance::Provider::_legacy_cache_path = sub { return '/trusted/listenbrainz.json' };
    local *Plugins::ListenBrainzGuidance::Provider::_library_db_path = sub { return '' };
    my $config = Plugins::ListenBrainzGuidance::Provider::guidance_provider_native_spi_config_v1({}, {});
    is($config->{options}{acquisition_mode}, 'listenbrainz', 'prepares through the ListenBrainz acquisition path');
    is($config->{options}{store_path}, '/trusted/listenbrainz.sqlite', 'uses isolated provider storage');
    is_deeply($config->{artifacts}, [], 'does not require LastMix evidence');
}
my $log_message = Plugins::ListenBrainzGuidance::Provider::_render_log_event({
    event => 'lastfm_lookup_requested', operation => 'artist.getSimilar',
    source => { label => 'Example', identity_kind => 'artist_mbid', mbid => 'example-id' },
});
like($log_message, qr/^ListenBrainz: requesting similar artists/, 'native lookup log identifies ListenBrainz');
unlike($log_message, qr/Last\.fm/, 'native lookup log does not claim to query Last.fm');
done_testing();
