#!/usr/bin/env perl
# Lists the offers of every active site of a profile, always reading the same pages.
#
# Usage: perl list-offers.pl <profile> [seen-links-file]
#
# The pages come from the "Pages to read" table in Profiles/<profile>/sources.md. Only sites
# with the status "active" are read. The optional file has one link per line: offers already in
# it are counted, but not listed.
#
# It ends with a coverage summary. A site without offers is only "EMPTY" if the page itself says
# so. Otherwise it is "FAILED", because its design may have changed.
#
# It needs curl and only uses modules included with Perl.
use strict;
use warnings;
use utf8;
use File::Temp qw(tempdir);
use FindBin;
use JSON::PP ();

binmode STDOUT, ':encoding(UTF-8)';
binmode STDERR, ':encoding(UTF-8)';
$| = 1;

my ($profile, $seen_file) = @ARGV;
die "Usage: perl list-offers.pl <profile> [seen-links-file]\n"
    unless defined $profile && $profile =~ /^[\w-]+$/;

my $sources = "$FindBin::Bin/../../../Profiles/$profile/sources.md";
my ($status, $pages) = read_sources($sources);
my %seen = defined $seen_file ? read_seen($seen_file) : ();

my @sites = grep { $status->{$_} eq 'active' } sort keys %$status;
die "No active sites in $sources\n" unless @sites;

# Sites are read at the same time, but the pages of each one go one by one, with a wait.
my $dir = tempdir(CLEANUP => 1);
my $parent = $$;
my %child;
for my $i (0 .. $#sites) {
    my $pid = fork();
    die "Could not start a process: $!\n" unless defined $pid;
    if ($pid == 0) {
        open my $out, '>:encoding(UTF-8)', "$dir/$i" or die $!;
        print $out read_site($sites[$i], $pages->{ $sites[$i] });
        close $out;
        # Leave without cleaning up: the temporary folder belongs to the parent
        require POSIX;
        POSIX::_exit(0);
    }
    $child{$pid} = $i;
}
1 while wait() != -1;

my (@summary, $read);
$read = 0;
for my $i (0 .. $#sites) {
    my $text = '';
    if (open my $in, '<:encoding(UTF-8)', "$dir/$i") {
        local $/;
        $text = <$in> // '';
    }
    my ($line, $offers) = split /\n/, $text, 2;
    $line = 'FAILED: the script stopped while reading it' unless $line;
    push @summary, "$sites[$i]: $line";
    $read++ unless $line =~ /^(FAILED|NOT SET UP)/;
    print "## $sites[$i]\n$line\n", $offers // '', "\n";
}
print "## Coverage: $read of ", scalar @sites, " active sites read\n";
print "- $_\n" for @summary;

# Reads one site and returns a summary line followed by its new offers
sub read_site {
    my ($site, $rows) = @_;
    return "NOT SET UP: it has no row in \"Pages to read\"\n" unless $rows && @$rows;

    my (%offer, @order, @errors, @unread, %limit);
    my ($pages_read, $says_empty) = (0, 0);
    my $first = 1;
    for my $row (@$rows) {
        $limit{ $row->{limit} } = 1 if $row->{limit};
        for my $address (expand($row->{page})) {
            # "{0+20}" in the address is a counter: 0, 20, 40...
            my ($start, $step) = $address =~ /\{(\d+)\+(\d+)\}/;
            my %in_address;
            for my $number (1 .. $row->{max}) {
                my $url = $address;
                if (defined $step) {
                    my $value = $start + $step * ($number - 1);
                    $url =~ s/\{\d+\+\d+\}/$value/;
                }
                elsif ($number > 1) {
                    $url .= ($address =~ /\?/ ? '&' : '?') . "page=$number";
                }
                sleep $row->{wait} unless $first;
                $first = 0;
                my ($html, $error) = fetch($url, $row->{wait});
                if ($error) { push @errors, "$url ($error)"; last; }
                $pages_read++;
                $says_empty = 1 if $row->{empty} && $html =~ /\Q$row->{empty}\E/i;
                my $added = 0;
                for my $found (find_offers($html, $url, $row->{links})) {
                    my $key = normalise($found->{url});
                    $added++ unless $in_address{$key}++;
                    push @order, $key unless $offer{$key};
                    $offer{$key} //= $found;
                }
                # With a counter, the list ends at the first page that adds nothing
                my $next = $number + 1;
                last unless defined $step ? $added : $html =~ /[?&;]page=$next(?!\d)/;
                push @unread, $address if $number == $row->{max};
            }
        }
    }

    my @new = grep { !$seen{$_} } @order;
    my $line;
    if (@order) {
        $line = sprintf 'READ: %d offers, %d new, %d pages', scalar @order, scalar @new, $pages_read;
        $line = "PARTLY $line" if @errors || @unread;
    }
    elsif ($says_empty) { $line = 'EMPTY: the site says it has no offers now'; }
    elsif ($pages_read) { $line = 'FAILED: the page loads but shows no offers. Its design may have changed'; }
    else                { $line = 'FAILED'; }
    $line .= '. Could not read: ' . join(', ', @errors) if @errors;
    $line .= '. More pages not read: ' . join(', ', @unread) if @unread;
    $line .= '. Known limit: ' . join('; ', sort keys %limit) if %limit;

    return "$line\n" . join '', map {
        my $o = $offer{$_};
        "- $o->{title} | $o->{text} | $o->{url}\n"
    } @new;
}

# Downloads a page. Returns its text, or undef and the reason.
# A refusal (401, 403, 429) is final. Anything else is tried once more.
sub fetch {
    my ($url, $wait) = @_;
    my $code = '000';
    for my $try (1 .. 2) {
        sleep($wait > 5 ? $wait : 5) if $try > 1;
        open my $curl, '-|', 'curl', '-sL', '--compressed', '-m', '60',
            '-w', '\n%{http_code}', '--', encode_url($url)
            or return (undef, 'could not run curl');
        binmode $curl;
        my $page = do { local $/; <$curl> } // '';
        close $curl;
        $code = $1 if $page =~ s/\n(\d{3})\z//;
        if ($code eq '200') {
            utf8::decode($page);
            return ($page, undef);
        }
        last if $code =~ /^(401|403|429)$/;
    }
    return (undef, $code eq '000' ? 'no connection' : "HTTP $code");
}

# Finds the links that match the pattern, with the text that follows each one
sub find_offers {
    my ($html, $page_url, $pattern) = @_;

    # Turn the items of an RSS feed into links
    $html =~ s{<item>(.*?)</item>}{
        my $item = $1;
        my ($title) = $item =~ m{<title>(.*?)</title>}s;
        my ($link)  = $item =~ m{<link>\s*(.*?)\s*</link>}s;
        my ($date)  = $item =~ m{<pubDate>(.*?)</pubDate>}s;
        my %place;
        my @places = grep { !$place{$_}++ } $item =~ m{<tt:(?:name|country)>([^<]+)<}g;
        '<a href="' . ($link // '') . '">' . ($title // '') . '</a> '
            . join(', ', @places) . ' ' . ($date // '');
    }gse;

    $html = links_from_sitemap($html) if $html =~ /<urlset\b/;
    $html = links_from_json($html) if $html =~ /^\s*\{/;

    $html =~ s/<(script|style|svg|noscript)\b.*?<\/\1>/ /gsi;
    $html =~ s/<!--.*?-->//gs;

    my (@found, %by_url);
    my @parts = split /(?=<a\s)/i, $html;
    my $current;
    for my $part (@parts) {
        my ($href) = $part =~ /^<a\s[^>]*?href\s*=\s*["']([^"']*)["']/i;
        if (defined $href) {
            $href = decode_entities($href);
            if ($href =~ /$pattern/) {
                my $url = absolute($href, $page_url);
                $current = $by_url{$url};
                unless ($current) {
                    $current = $by_url{$url} = { url => $url, title => '', text => '' };
                    push @found, $current;
                }
                my ($name) = $part =~ /^<a\s[^>]*>(.*?)<\/a>/si;
                my ($heading) = ($name // '') =~ /<h\d[^>]*>(.*?)<\/h\d>/si;
                my $title = plain($heading // $name // '');
                $current->{title} = substr $title, 0, 120 unless length $current->{title};
            }
        }
        next unless $current;
        my $text = plain($part);
        $current->{text} = substr "$current->{text} $text", 0, 260
            if length $current->{text} < 260;
    }
    for my $offer (@found) {
        # The text usually starts by repeating the title
        $offer->{text} =~ s/^\s*(?:job\s+)?(?:\Q$offer->{title}\E)?\s*//;
        $offer->{title} = title_from_address($offer->{url})
            if $offer->{title} =~ /^(?:(?:apply|view|see|learn|read)\b.{0,12})?$/i;
    }
    return @found;
}

# Some links are only a button, such as "Apply now", and the title is somewhere else
sub title_from_address {
    my ($url) = @_;
    $url =~ s/[?#].*//;
    my @parts = grep { length && !/^[0-9a-f-]{36}$/ } split m{/}, $url;
    my $title = $parts[-1];
    $title =~ s/-+/ /g;
    return "$title (from the address)";
}

# A sitemap only has addresses: take the title and the place from them
sub links_from_sitemap {
    my ($xml) = @_;
    my $links = '';
    while ($xml =~ m{<loc>\s*([^<]+?)\s*</loc>}g) {
        my $url = $1;
        my ($place, $title) = $url =~ m{([^/]+)/([^/]+)/?$} or next;
        $title =~ s/_[A-Z]*\d[\w-]*$//;
        s/-+/ /g for $place, $title;
        $links .= qq{<a href="$url">$title</a> $place };
    }
    return $links;
}

# Workable feed: a list of jobs with their title, address and place
sub links_from_json {
    my ($text) = @_;
    my $data = eval { JSON::PP->new->decode($text) };
    return '' unless ref $data eq 'HASH' && ref $data->{jobs} eq 'ARRAY';
    my $links = '';
    for my $job (@{ $data->{jobs} }) {
        my @values = map { $_ // '' } @$job{qw(url title city country published_on)};
        for (@values) { s/&/&amp;/g; s/</&lt;/g; s/"/&quot;/g; }
        my ($url, $title, @details) = @values;
        $links .= qq{<a href="$url">$title</a> @details };
    }
    return $links;
}

# Reads the status of each site and the pages to read from sources.md
sub read_sources {
    my ($file) = @_;
    open my $in, '<:encoding(UTF-8)', $file or die "Could not open $file: $!\n";
    my (%status, %pages, $in_pages);
    while (my $line = <$in>) {
        $line =~ s/\s+\z//;
        $in_pages = $line =~ /^## Pages to read/ if $line =~ /^## /;
        next unless $line =~ /^\|/;
        my @cell = map { s/^\s+|\s+$//gr } split /\|/, $line, -1;
        shift @cell;
        next if $cell[0] =~ /^(-+|Name|Site)$/;
        if ($in_pages) {
            my ($site, $page, $links, $max, $wait, $empty, $limit) = @cell;
            s/^`|`$//g for $page, $links;
            push @{ $pages{$site} }, {
                page => $page, links => qr/$links/, max => $max || 1,
                wait => $wait || 3, empty => $empty, limit => $limit,
            };
        }
        else { $status{ $cell[0] } = $cell[2]; }
    }
    for my $site (keys %pages) {
        warn "\"$site\" has pages to read but is not in the list of sites\n" unless $status{$site};
    }
    return (\%status, \%pages);
}

sub read_seen {
    my ($file) = @_;
    open my $in, '<:encoding(UTF-8)', $file or die "Could not open $file: $!\n";
    my %links;
    while (my $link = <$in>) {
        $link =~ s/^\s+|\s+$//g;
        $links{ normalise($link) } = 1 if length $link;
    }
    return %links;
}

# "site/{a,b}" becomes "site/a" and "site/b". Counters such as "{0+20}" are left as they are.
sub expand {
    my ($address) = @_;
    return $address unless $address =~ /^(.*?)\{(?!\d+\+\d+\})([^}]*)\}(.*)$/;
    my ($before, $list, $after) = ($1, $2, $3);
    return map { "$before$_$after" } split /\s*,\s*/, $list;
}

# The same link can be written in several ways. This gives one form to compare.
sub normalise {
    my ($url) = @_;
    utf8::encode($url);
    $url =~ s/%([0-9A-Fa-f]{2})/chr hex $1/ge;
    utf8::decode($url);
    $url =~ s/#.*//;
    $url =~ s/[?&](?:utm_|source=)[^&]*//g;
    $url =~ s{^https?://(www\.)?}{};
    $url =~ s{/+$}{};
    return lc $url;
}

sub encode_url {
    my ($url) = @_;
    utf8::encode($url);
    $url =~ s/([^\x21-\x7e])/sprintf '%%%02X', ord $1/ge;
    return $url;
}

sub absolute {
    my ($href, $page_url) = @_;
    return $href if $href =~ /^https?:/i;
    my ($scheme, $host) = $page_url =~ m{^(https?:)//([^/]+)};
    return "$scheme$href" if $href =~ m{^//};
    return "$scheme//$host$href" if $href =~ m{^/};
    (my $folder = $page_url) =~ s{[?#].*}{};
    $folder =~ s{[^/]*$}{};
    return "$folder$href";
}

sub plain {
    my ($html) = @_;
    $html =~ s/<[^>]*>/ /g;
    $html =~ s/<[^>]*$//;
    $html = decode_entities($html);
    $html =~ s/[|\s]+/ /g;
    $html =~ s/^ | $//g;
    return $html;
}

sub decode_entities {
    my ($text) = @_;
    my %named = (
        amp => '&', lt => '<', gt => '>', quot => '"', apos => "'", nbsp => ' ', middot => '·',
        ndash => '–', mdash => '—', euro => '€', pound => '£',
    );
    $text =~ s/&#x([0-9a-f]+);/chr hex $1/gei;
    $text =~ s/&#(\d+);/chr $1/ge;
    $text =~ s/&(\w+);/$named{$1} \/\/ "&$1;"/ge;
    return $text;
}
