#!/bin/sh

test_description='check that --strict-walk rejects walks of open fids'

. `dirname $0`/sharness.sh

export DIOD_SERVER_ANAME=$SHARNESS_TRASH_DIRECTORY/export
test_under_diod socketpair \
    --config-file=/dev/null --debug=0x1 \
    --allsquash --no-auth --strict-walk \
    --export $DIOD_SERVER_ANAME

diodlog="${SHARNESS_TEST_DIRECTORY}/${SHARNESS_TEST_NAME}.diod.log"

test_expect_success '(re-)create export directory' '
	rm -rf export &&
	mkdir export &&
	chmod 777 export &&
	mkdir export/subdir &&
	echo hello >export/testfile
'
test_expect_success 'Twalk on an unopened fid works' '
	$PATH_DIODCLI ls subdir &&
	$PATH_DIODCLI read testfile >read.out &&
	test_cmp export/testfile read.out
'
test_expect_success 'Twalk on an open fid fails with EBUSY' '
	test_must_fail $PATH_DIODCLI bug-open-walk subdir 2>walk.err &&
	test_grep "Device or resource busy" walk.err
'
test_expect_success 'Txattrwalk on an open fid fails with EBUSY' '
	test_must_fail $PATH_DIODCLI bug-open-xattrwalk testfile 2>xwalk.err &&
	test_grep "Device or resource busy" xwalk.err
'
test_expect_success 'the server logged both rejections' '
	grep "walk: fid [0-9]* is open" $diodlog &&
	grep "xattrwalk: fid [0-9]* is open" $diodlog
'
test_expect_success 'Tgetattr and Tsetattr on an open fid still work' '
	dd if=/dev/urandom count=1 of=export/testfile2 &&
	$PATH_DIODCLI bug-open-rm-getattr testfile2 &&
	dd if=/dev/urandom count=1 of=export/testfile3 &&
	$PATH_DIODCLI bug-open-rm-setattr testfile3
'

test_done
