#include <stdio.h>
#include <errno.h>
#include <string.h>

int main(void)
{
    FILE *fp = fopen("file_test.txt", "w");

    if (fp == NULL) {
        printf("errno = %d\n", errno);
        printf("Error: %s\n", strerror(errno));
        return 1;
    }

    fprintf(fp, "Hello Spike\n");
    fclose(fp);

    printf("FILE_TEST_OK\n");
    return 0;
}
