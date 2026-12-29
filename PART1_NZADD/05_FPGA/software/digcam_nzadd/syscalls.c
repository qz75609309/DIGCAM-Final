extern int __wrap_kill(int pid, int sig);
extern int __wrap_getpid(void);

int _kill(int pid, int sig)
{
    return __wrap_kill(pid, sig);
}

int _getpid(void)
{
    return __wrap_getpid();
}
