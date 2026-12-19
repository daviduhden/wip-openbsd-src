#!/usr/bin/env perl
# Convert ShellCheck JSON output to SARIF 2.1.0 for GitHub code scanning.
use strict;
use warnings;
use Cwd qw(getcwd);
use JSON::PP qw(decode_json);

die "usage: $0 INPUT.json OUTPUT.sarif\n" unless @ARGV == 2;
my ($input, $output) = @ARGV;

open my $in, '<', $input or die "cannot read $input: $!\n";
my $raw = do { local $/; <$in> };
close $in or die "cannot close $input: $!\n";

my $data = length($raw) ? decode_json($raw) : [];
my $comments = ref($data) eq 'HASH' ? ($data->{comments} // []) : $data;
die "unexpected ShellCheck JSON in $input\n" unless ref($comments) eq 'ARRAY';

my $cwd = getcwd();
$cwd =~ s{/$}{};

sub relative_uri {
	my ($file) = @_;
	return '' unless defined $file && length $file;
	$file =~ s{\\}{/}g;
	if ($file =~ m{^\Q$cwd\E/(.*)$}) {
		$file = $1;
	} elsif ($file =~ m{^/}) {
		$file =~ s{^/+}{};
	}
	$file =~ s{^\./}{};
	return $file;
}

my %level_map = (
	error => 'error',
	warning => 'warning',
	info => 'note',
	style => 'note',
);

my (%rule_index, @rules, @results);
for my $comment (@$comments) {
	die "invalid ShellCheck JSON comment in $input\n"
	    unless ref($comment) eq 'HASH';
	my $code = $comment->{code};
	next unless defined $code && length $code;
	my $rule_id = "SC$code";
	my $severity = $comment->{level} // 'warning';
	my $level = $level_map{$severity} // 'warning';

	if (!exists $rule_index{$rule_id}) {
		$rule_index{$rule_id} = scalar @rules;
		push @rules, {
			id => $rule_id,
			name => $rule_id,
			shortDescription => {
				text => "ShellCheck rule $rule_id",
			},
			helpUri => "https://www.shellcheck.net/wiki/$rule_id",
			defaultConfiguration => {
				level => $level,
			},
			properties => {
				tags => ['shell', 'linter'],
			},
		};
	}

	my $line = $comment->{line} // 1;
	$line = 1 if $line < 1;
	my $column = $comment->{column} // 1;
	$column = 1 if $column < 1;
	my $end_line = $comment->{endLine} // $line;
	$end_line = $line if $end_line < $line;
	my $end_column = $comment->{endColumn} // $column;
	if ($end_line == $line && $end_column <= $column) {
		$end_column = $column + 1;
	} elsif ($end_column < 1) {
		$end_column = 1;
	}

	my $message = $comment->{message} // "ShellCheck diagnostic $rule_id";
	push @results, {
		ruleId => $rule_id,
		ruleIndex => $rule_index{$rule_id},
		level => $level,
		message => {
			text => $message,
		},
		locations => [{
			physicalLocation => {
				artifactLocation => {
					uri => relative_uri($comment->{file}),
				},
				region => {
					startLine => $line,
					startColumn => $column,
					endLine => $end_line,
					endColumn => $end_column,
				},
			},
		}],
	};
}

my $sarif = {
	'$schema' => 'https://json.schemastore.org/sarif-2.1.0.json',
	version => '2.1.0',
	runs => [{
		tool => {
			driver => {
				name => 'ShellCheck',
				informationUri => 'https://www.shellcheck.net/',
				rules => \@rules,
			},
		},
		automationDetails => {
			id => 'shellcheck/',
		},
		results => \@results,
	}],
};

open my $out, '>', $output or die "cannot write $output: $!\n";
print {$out} JSON::PP->new->utf8->canonical->pretty->encode($sarif)
    or die "cannot write $output: $!\n";
close $out or die "cannot close $output: $!\n";
