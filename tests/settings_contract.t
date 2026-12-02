use strict;
use warnings;
use Test::More;
use lib '.';
{
    package LocalPrefs;
    sub new { bless {values => {}}, shift }
    sub init { my ($self, $defaults) = @_; $self->{values}{$_} = $defaults->{$_} for grep { !exists $self->{values}{$_} } keys %$defaults }
    sub get { $_[0]{values}{$_[1]} }
    sub set { $_[0]{values}{$_[1]} = $_[2] }
    package Slim::Utils::Prefs;
    our $PREFS = LocalPrefs->new;
    sub preferences { $PREFS }
    $INC{'Slim/Utils/Prefs.pm'} = __FILE__;
    package Slim::Web::Settings;
    sub handler { $_[2] }
    $INC{'Slim/Web/Settings.pm'} = __FILE__;
    package Plugins::ListenBrainzGuidance::GraphJobs;
    sub status { { progress => {} } }
    sub graph_status { {} }
    $INC{'Plugins/ListenBrainzGuidance/GraphJobs.pm'} = __FILE__;
}
require 'ListenBrainzGuidance/Provider.pm';
$INC{'Plugins/ListenBrainzGuidance/Provider.pm'} = __FILE__;
require 'ListenBrainzGuidance/PersistenceLog.pm';
$INC{'Plugins/ListenBrainzGuidance/PersistenceLog.pm'} = __FILE__;
require 'ListenBrainzGuidance/Settings.pm';
my $page = 'ListenBrainzGuidance/HTML/EN/plugins/ListenBrainzGuidance/settings/listenbrainzguidance.html';
open my $fh, '<', $page or die $!;
my $html = do { local $/; <$fh> };
like($html, qr/settings\/footer\.html/, 'settings have an explicit Save button');
like($html, qr/pref_listenbrainz_track_influence/, 'recording influence is configurable');
like($html, qr/pref_listenbrainz_artist_mode/, 'artist strategy is configurable');
like($html, qr/pref_retrieval_policy/, 'offline retrieval policy is configurable');
like($html, qr/pref_storage_scope/, 'offline storage scope is configurable');
unlike($html, qr/pref_api_key|pref_source/, 'Last.fm credentials and source are not exposed');
Plugins::ListenBrainzGuidance::Settings->handler(undef, {
    saveSettings => 1, pref_listenbrainz_track_influence => 0,
    pref_listenbrainz_artist_level => 80, pref_listenbrainz_artist_mode => 'bounded_influence',
    pref_artist_result_limit => '',
});
is($Slim::Utils::Prefs::PREFS->get('listenbrainz_track_influence'), 0, 'zero influence is preserved');
is($Slim::Utils::Prefs::PREFS->get('listenbrainz_artist_level'), 80, 'artist strength is saved');
is($Slim::Utils::Prefs::PREFS->get('listenbrainz_artist_mode'), 'bounded_influence', 'artist mode is saved');
is($Slim::Utils::Prefs::PREFS->get('artist_result_limit'), 0, 'empty limit represents unlimited');
done_testing();
